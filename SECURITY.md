# Security

Dayleaf processes caller-supplied input and may fetch URLs from feeds, article links, and image fields. Treat manifests and source feeds as untrusted input.

The built-in transport only permits HTTP(S) destinations that resolve to public addresses, rejects credentials in URLs, and applies response-size limits. These checks reduce common server-side request risks but do not make an application secure by themselves.

Hosts should use network egress controls, request timeouts, rate limits, temporary output directories, and a content policy appropriate to their deployment. Do not use the engine to republish material unless you have the necessary rights. Review HTML, images, and fonts before distributing an edition.

Do not report secrets, private feed URLs, or personal data in public issues. For a suspected vulnerability, contact the maintainer privately with a minimal reproduction and affected version. Do not include credentials in the report.
