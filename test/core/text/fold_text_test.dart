import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/text/fold_text.dart';

void main() {
  test('gives one form to letters typed interchangeably', () {
    expect(foldText('قهوة'), foldText('قهوه'));
    expect(foldText('أكل'), foldText('اكل'));
    expect(foldText('إيجار'), foldText('ايجار'));
    expect(foldText('مستشفى'), foldText('مستشفي'));
  });

  test('drops vowel marks, tatweel and direction marks', () {
    expect(foldText('قَهْوَة'), 'قهوه');
    expect(foldText('قهـــوة'), 'قهوه');
    expect(foldText('\u200Fقهوة\u200E'), 'قهوه');
  });

  test('uses ASCII digits and lower case', () {
    expect(foldText('Uber ٤٥ ۷'), 'uber 45 7');
  });

  test('returns plain text unchanged', () {
    expect(foldText('coffee 45'), 'coffee 45');
    expect(foldText(''), '');
  });
}
