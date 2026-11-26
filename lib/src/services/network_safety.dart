import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

typedef AddressResolver = Future<List<InternetAddress>> Function(String host);

Future<List<InternetAddress>> _lookup(String host) =>
    InternetAddress.lookup(host);

/// A bounded HTTP client that validates DNS and pins the socket to the
/// validated address. This closes the DNS-rebinding gap between preflight and
/// the actual connection. Redirects are followed only after the destination
/// is validated again, and response bodies are streamed with a hard limit.
class SafeHttpTransport {
  final AddressResolver resolver;
  final int maxRedirects;

  const SafeHttpTransport({this.resolver = _lookup, this.maxRedirects = 2});

  Future<SafeHttpResponse> get(
    Uri uri, {
    int maxBytes = 3 * 1024 * 1024,
    Map<String, String>? headers,
  }) async {
    var current = uri;
    for (var redirect = 0; redirect <= maxRedirects; redirect++) {
      final addresses = await publicAddresses(current, resolver: resolver);
      if (addresses.isEmpty) {
        throw const FormatException('Destination is not public');
      }
      final address = addresses.first;
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10)
        ..idleTimeout = const Duration(seconds: 15)
        ..connectionFactory = (requestUri, proxyHost, proxyPort) {
          if (requestUri.host != current.host) {
            throw const FormatException('Connection host changed unexpectedly');
          }
          final socket = requestUri.scheme == 'https'
              ? Socket.connect(address.address, requestUri.port).then(
                  (socket) =>
                      SecureSocket.secure(socket, host: requestUri.host),
                )
              : Socket.connect(address.address, requestUri.port);
          return Future.value(ConnectionTask.fromSocket(socket, () {}));
        };
      try {
        final request = await client
            .getUrl(current)
            .timeout(const Duration(seconds: 10));
        request.followRedirects = false;
        headers?.forEach(request.headers.set);
        final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
        if (response.statusCode >= 300 && response.statusCode < 400) {
          final location = response.headers.value(HttpHeaders.locationHeader);
          if (location == null || redirect == maxRedirects) {
            throw const FormatException('Too many or invalid redirects');
          }
          current = current.resolve(location);
          if (current.scheme != 'http' && current.scheme != 'https') {
            throw const FormatException('Redirect must remain HTTP(S)');
          }
          continue;
        }
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('HTTP ${response.statusCode}', uri: current);
        }
        final builder = BytesBuilder(copy: false);
        var total = 0;
        await response
            .forEach((chunk) {
              total += chunk.length;
              if (total > maxBytes) {
                throw const FormatException(
                  'Response exceeds the configured size limit',
                );
              }
              builder.add(chunk);
            })
            .timeout(const Duration(seconds: 15));
        return SafeHttpResponse(
          current,
          Uint8List.fromList(builder.takeBytes()),
        );
      } finally {
        client.close(force: true);
      }
    }
    throw const FormatException('Too many redirects');
  }
}

class SafeHttpResponse {
  final Uri uri;
  final Uint8List bytes;

  const SafeHttpResponse(this.uri, this.bytes);

  String get text => utf8.decode(bytes, allowMalformed: true);
}

Future<bool> isPublicHttpUrl(
  String value, {
  AddressResolver resolver = _lookup,
}) async {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return false;
  }
  return (await publicAddresses(uri, resolver: resolver)).isNotEmpty;
}

Future<List<InternetAddress>> publicAddresses(
  Uri uri, {
  AddressResolver resolver = _lookup,
}) async {
  if ((uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return const [];
  }
  final host = uri.host.toLowerCase();
  if (host == 'localhost' ||
      host.endsWith('.localhost') ||
      host == 'metadata.google.internal' ||
      host == 'metadata') {
    return const [];
  }
  try {
    final addresses = await resolver(host).timeout(const Duration(seconds: 10));
    final public = addresses.where(_isPublicAddress).toList(growable: false);
    // Prefer IPv4 for broad Lambda/container compatibility while still
    // validating every resolved address before selecting one.
    public.sort((a, b) {
      final aRank = a.type == InternetAddressType.IPv4 ? 0 : 1;
      final bRank = b.type == InternetAddressType.IPv4 ? 0 : 1;
      return aRank.compareTo(bRank);
    });
    return public;
  } catch (_) {
    return const [];
  }
}

bool _isPublicAddress(InternetAddress address) {
  if (address.type == InternetAddressType.IPv6) {
    final value = address.address.toLowerCase();
    if (value == '::' ||
        value == '::1' ||
        value.startsWith('fc') ||
        value.startsWith('fd') ||
        value.startsWith('fe8') ||
        value.startsWith('fe9') ||
        value.startsWith('fea') ||
        value.startsWith('feb') ||
        value.startsWith('ff')) {
      return false;
    }
    if (value.startsWith('::ffff:')) {
      return _isPublicIpv4(value.substring(7));
    }
    return true;
  }
  return _isPublicIpv4(address.address);
}

bool _isPublicIpv4(String value) {
  final octets = value.split('.').map(int.tryParse).toList();
  if (octets.length != 4 || octets.any((value) => value == null)) return false;
  final a = octets[0]!;
  final b = octets[1]!;
  final c = octets[2]!;
  return a != 0 &&
      a != 10 &&
      a != 127 &&
      a < 224 &&
      !(a == 100 && b >= 64 && b <= 127) &&
      !(a == 169 && b == 254) &&
      !(a == 172 && b >= 16 && b <= 31) &&
      !(a == 192 && b == 0 && c == 0) &&
      !(a == 192 && b == 0 && c == 2) &&
      !(a == 192 && b == 168) &&
      !(a == 198 && b >= 18 && b <= 19) &&
      !(a == 198 && b == 51 && c == 100) &&
      !(a == 203 && b == 0 && c == 113);
}
