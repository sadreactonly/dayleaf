part of '../epub_builder.dart';

// Shared escaping keeps placeholders and generated XML consistent.
String _imgTag(String url) => '<img src="${_esc(url)}"/>';

String _esc(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
