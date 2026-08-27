import 'package:flutter_test/flutter_test.dart';
import 'package:cyclewheel/core/constants/iap_constants.dart';
import 'package:cyclewheel/models/cycle_models.dart';

void main() {
  test('ten coin packs and remove ads ids', () {
    expect(IapConstants.coinPackIds.length, 10);
    expect(IapConstants.coinPackIds.first, 'cw_pack_1');
    expect(IapConstants.coinPackIds.last, 'cw_pack_10');
    expect(IapConstants.removeAdsProductId, 'cw_remove_ads');
    expect(IapConstants.remoteConfigUrl, 'https://api2.blwsmartware.net/N254.json');
  });

  test('wheel rotates through slices', () {
    const board = WheelBoard(
      id: 'test_wheel',
      name: 'Test',
      purpose: WheelPurpose.custom,
      intervalDays: 3,
      segments: [
        WheelSegment(id: 'a', name: 'Italian', colorValue: 0xFFF26B2C, iconCodePoint: 0),
        WheelSegment(id: 'b', name: 'Mexican', colorValue: 0xFF2A9B8F, iconCodePoint: 0),
      ],
    );
    expect(board.segments.length, 2);
    expect(board.current?.name, 'Italian');
    expect(board.next?.name, 'Mexican');
    expect(board.intervalDays, 3);
  });
}
