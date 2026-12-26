import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:indra_converter/logic.dart';

void main() {
  final i = im.Image(width: 200, height: 100);
  test('crop', () => expect(crop(i, 0, 0, 0.5, 1).width, 100));
  test('shrink', () => expect(shrinkImage(i, 20).length, lessThanOrEqualTo(20480)));
  test('convert', () => expect(decode(encode(i, 'png')).height, 100));
  test('bad file', () => expect(() => decode(encode(i, 'png').sublist(0, 4)), throwsA(anything)));
}
