#import <XCTest/XCTest.h>
#import "MBAudioEngine.h"

NS_ASSUME_NONNULL_BEGIN

/// 音声出力デバイスに触れず、レンダーコールバックの変換処理だけを検証する。
@interface MBAudioEngine (Testing)
- (void)renderIntoBufferList:(AudioBufferList *)bufferList frameCount:(UInt32)frameCount;
@end

static const UInt32 kFrames = 4;

@interface MBAudioEngineTests : XCTestCase {
    float _left[4];
    float _right[4];
}
@end

@implementation MBAudioEngineTests

/// 非インターリーブ 2ch のバッファへ kFrames 分レンダーし、_left / _right に受ける
- (void)renderWithEngine:(MBAudioEngine *)engine {
    for (UInt32 i = 0; i < kFrames; i++) {
        _left[i] = _right[i] = 9.0f; // 書き残しを検出するための番兵
    }
    struct {
        UInt32 count;
        AudioBuffer buffers[2];
    } storage;
    storage.count = 2;
    storage.buffers[0] = (AudioBuffer){ 1, sizeof(_left), _left };
    storage.buffers[1] = (AudioBuffer){ 1, sizeof(_right), _right };
    [engine renderIntoBufferList:(AudioBufferList *)&storage frameCount:kFrames];
}

- (void)testDeinterleavesSamplesAndFillsShortageWithSilence {
    MBAudioEngine *engine = [[MBAudioEngine alloc] initWithVolumePercent:100];
    const int16_t samples[] = { 16384, -16384, -32768, 8192 }; // 2 フレーム分
    [engine enqueueSamples:samples count:4];

    [self renderWithEngine:engine];

    XCTAssertEqual(_left[0], 0.5f);
    XCTAssertEqual(_right[0], -0.5f);
    XCTAssertEqual(_left[1], -1.0f);
    XCTAssertEqual(_right[1], 0.25f);
    for (UInt32 i = 2; i < kFrames; i++) {
        XCTAssertEqual(_left[i], 0.0f);
        XCTAssertEqual(_right[i], 0.0f);
    }
}

- (void)testConsumesSamplesInOrderAcrossCallbacks {
    MBAudioEngine *engine = [[MBAudioEngine alloc] initWithVolumePercent:100];
    int16_t samples[16];
    for (int i = 0; i < 16; i++) {
        samples[i] = (int16_t)(i * 1024);
    }
    [engine enqueueSamples:samples count:16];

    [self renderWithEngine:engine];
    XCTAssertEqual(_left[0], 0.0f);
    XCTAssertEqual(_right[3], 7 * 1024 / 32768.0f);

    [self renderWithEngine:engine];
    XCTAssertEqual(_left[0], 8 * 1024 / 32768.0f);
    XCTAssertEqual(_right[3], 15 * 1024 / 32768.0f);
}

- (void)testVolumeScalesOutputAndZeroIsSilent {
    MBAudioEngine *engine = [[MBAudioEngine alloc] initWithVolumePercent:50];
    const int16_t samples[] = { 16384, 16384 };
    [engine enqueueSamples:samples count:2];
    [self renderWithEngine:engine];
    XCTAssertEqual(_left[0], 0.25f);

    [engine setVolumePercent:0];
    [engine enqueueSamples:samples count:2];
    [self renderWithEngine:engine];
    XCTAssertEqual(_left[0], 0.0f);
    XCTAssertEqual(_right[0], 0.0f);
}

@end

NS_ASSUME_NONNULL_END
