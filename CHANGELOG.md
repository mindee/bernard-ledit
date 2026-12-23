# Bernard l'Édit Changelog

## Unreleased

## v0.2.0-alpha2 - 2026-12-23

### Breaking changes
* Suspend support for macOS on Intel. CI and release builds target Apple Silicon only.

## v0.2.0-alpha1 - 2026-12-22

### Changes
* Add HEIC and HEIF image decoding. This requires system libheif 1.17 or later and an HEVC decoder plugin, such as libde265 or FFmpeg.
* Add polygon-based image cropping.
* Statically link PDFium in core and binding builds. Keep libheif as a system dependency.
* Return an error when JPEG compression does not reduce the image size.

### Breaking changes
* Remove the no-op Rust features `pdf`, `image`, and `full`. PDF and image functionality is always available. Remove these feature flags from Rust dependency declarations.
* Remove the legacy `Point`, `Polygon`, and PDF bitmap APIs from the Java, Python, and PHP bindings.
* Remove unused PDF APIs, including text stripping, `add_text`, page character listing, and the page `size`, `is_empty`, and rotation accessors.
* Change PDF page rendering to return `Image` objects, and use `to_bytes()` to serialize documents.
* Require byte buffers for Python image and PDF inputs. Paths and file-like objects are not accepted.
* Raise the minimum supported Python version from 3.9 to 3.10.

## v0.1.0 - 2026-10-27
### Changes
* :tada: first stable release!


## v0.1.0-alpha2 - 2026-10-26
### Fixes
* :bug: fix release script


## v0.1.0-alpha1 - 2026-10-23
### Changes
* :tada: first release!
* :sparkles: add support for image and PDF SDK:
  * Splitting
  * Cropping
  * Text extraction
  * Compression
  * PDF Page manipulation
* :sparkles: add support for python bindings through `PyO3`
* :sparkles: add support for PHP bindings through `ext-php-rs`
