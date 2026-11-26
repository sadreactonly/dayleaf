part of '../epub_builder.dart';

// XHTML wrappers, EPUB package metadata, and NCX navigation documents.
String _xhtml(String title, String bodyContent) =>
    '''
<?xml version="1.0" encoding="utf-8"?>
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.1//EN" "http://www.w3.org/TR/xhtml11/DTD/xhtml11.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
  <title>${_esc(title)}</title>
  <link rel="stylesheet" type="text/css" href="styles.css"/>
</head>
<body>
$bodyContent
</body>
</html>
''';

String _containerXml() => '''
<?xml version="1.0" encoding="utf-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>
''';

String _contentOpf(
  PreparedEdition edition,
  List<String> imageNames, {
  bool hasFont = false,
  required EditionTemplate template,
  required String identifier,
}) {
  final manifest = StringBuffer();
  final spine = StringBuffer();

  manifest.write(
    '<item id="front" href="front.xhtml" media-type="application/xhtml+xml"/>',
  );
  spine.write('<itemref idref="front"/>');
  manifest.write(
    '<item id="contents" href="contents.xhtml" media-type="application/xhtml+xml"/>',
  );
  spine.write('<itemref idref="contents"/>');

  var sectionIndex = 0;
  for (final section in edition.sections) {
    manifest.write(
      '<item id="sec_$sectionIndex" href="sec_$sectionIndex.xhtml" media-type="application/xhtml+xml"/>',
    );
    spine.write('<itemref idref="sec_$sectionIndex"/>');
    for (final article in section.articles) {
      manifest.write(
        '<item id="art_${article.index}" href="art_${article.index}.xhtml" media-type="application/xhtml+xml"/>',
      );
      spine.write('<itemref idref="art_${article.index}"/>');
    }
    sectionIndex++;
  }

  for (var i = 0; i < imageNames.length; i++) {
    manifest.write(
      '<item id="img_$i" href="${imageNames[i]}" media-type="image/jpeg"/>',
    );
  }
  if (hasFont) {
    manifest.write(
      '<item id="masthead-font" href="fonts/masthead.ttf" media-type="application/x-font-ttf"/>',
    );
  }

  return '''
<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" unique-identifier="bookid" version="2.0">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>${_esc(edition.title)}</dc:title>
    <dc:creator>${_esc(edition.paperName)}</dc:creator>
    <meta name="daily:template" content="${template.name}"/>
    <dc:language>en</dc:language>
    <dc:identifier id="bookid">$identifier</dc:identifier>
  </metadata>
  <manifest>
    $manifest
    <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
    <item id="css" href="styles.css" media-type="text/css"/>
  </manifest>
  <spine toc="ncx">
    $spine
  </spine>
</package>
''';
}

String _tocNcx(PreparedEdition edition, String identifier) {
  final navPoints = StringBuffer();
  var play = 1;
  navPoints.write('''
<navPoint id="front" playOrder="${play++}">
  <navLabel><text>Front Page</text></navLabel>
  <content src="front.xhtml"/>
</navPoint>
<navPoint id="contents" playOrder="${play++}">
  <navLabel><text>What&apos;s in this issue</text></navLabel>
  <content src="contents.xhtml"/>
</navPoint>
''');

  var sectionIndex = 0;
  for (final section in edition.sections) {
    navPoints.write('''
<navPoint id="sec_$sectionIndex" playOrder="${play++}">
  <navLabel><text>${_esc(section.title)}</text></navLabel>
  <content src="sec_$sectionIndex.xhtml"/>
''');
    for (final article in section.articles) {
      navPoints.write('''
<navPoint id="art_${article.index}" playOrder="${play++}">
  <navLabel><text>${_esc(article.title)}</text></navLabel>
  <content src="${article.href()}"/>
</navPoint>
''');
    }
    navPoints.write('</navPoint>');
    sectionIndex++;
  }

  return '''
<?xml version="1.0" encoding="utf-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head>
    <meta name="dtb:uid" content="$identifier"/>
    <meta name="dtb:depth" content="2"/>
  </head>
  <docTitle><text>${_esc(edition.title)}</text></docTitle>
  <navMap>
    $navPoints
  </navMap>
</ncx>
''';
}
