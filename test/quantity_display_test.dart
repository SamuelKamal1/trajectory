import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/utils/quantity_display.dart';

void main() {
  test('countable units have singular and Arabic labels',(){
    expect(quantityLabel(1,'pages'),'1 page');expect(quantityLabel(2,'pages'),'2 pages');
    expect(quantityLabel(1,'questions',arabic:true),'1 سؤال');expect(quantityLabel(5,'pages',arabic:true),'5 صفحات');
    expect(quantityLabel(1,'exercises'),'1 exercise');expect(quantityLabel(1,'chapters'),'1 chapter');expect(quantityLabel(1,'words'),'1 word');
  });
  test('known smaller units preserve quantity and identify new unit', () {
    expect(quantityLabel(.3, 'km'), '300 m');
    expect(quantityLabel(.3, 'كم', arabic: true), '300 متر');
    expect(quantityLabel(.3, 'kg'), '300 g');
    expect(quantityLabel(.3, 'hours'), '1080 s');
    expect(quantityLabel(.3, 'minutes'), '18 s');
    expect(quantityLabel(.01, 'minutes'), '600 ms');
    expect(quantityLabel(3, 'km'), '3 km');
  });
  test('time units read in the app language', () {
    expect(quantityLabel(20, 'minutes'), '20 minutes');
    expect(quantityLabel(1, 'minutes'), '1 minute');
    expect(quantityLabel(20, 'minutes', arabic: true), '20 دقيقة');
    expect(quantityLabel(5, 'minutes', arabic: true), '5 دقائق');
    expect(quantityLabel(2, 'hours', arabic: true), '2 ساعة');
    expect(quantityLabel(20, 'دقيقة', arabic: true), '20 دقيقة');
  });
  test('custom and indivisible units never show zero for positive work', () {
    expect(quantityLabel(.3, 'page'), 'Less than 1 page');
    expect(quantityLabel(.01, 'custom', arabic: true), 'أقل من ١ custom');
    expect(quantityLabel(0, 'page'), '0 page');
    expect(quantityLabel(.3, 'KM/h'), 'Less than 1 KM/h');
  });
}
