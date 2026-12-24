#import <AudioToolbox/AudioToolbox.h>
#import <Foundation/Foundation.h>
#import "MBPorts.h"

NS_ASSUME_NONNULL_BEGIN

/// 音声出力(Default Output AudioUnit)。コアから供給されたステレオ int16 の PCM を
/// キューから消費し、出力フォーマット(float32)へ変換します。
/// AVAudioSourceNode は macOS 10.15 以降のため、10.13 から使える AudioUnit を直接使う。
@interface MBAudioEngine : NSObject <MBAudioOutPort>

- (instancetype)initWithVolumePercent:(NSUInteger)volumePercent;

/// 消費キューに PCM(int16 ×2ch)を追加(エミュレーションスレッドから呼ばれる)
- (void)pushSamples:(NSData *)samples;

/// 音量の動的変更 (0-100)
- (void)setVolumePercent:(NSUInteger)volumePercent;

/// 既定の出力デバイスを開いて再生を始める。出力デバイスを開けなければ NO
- (BOOL)start;

@end

NS_ASSUME_NONNULL_END
