#import "MBAudioEngine.h"
#import "MBPorts.h"

NS_ASSUME_NONNULL_BEGIN

static const NSUInteger kOutputSampleRate = 48000;

@interface MBAudioEngine ()
@property (nonatomic, strong) NSMutableData *sampleBuffer;
@property (nonatomic) NSLock *bufferLock; // sampleBuffer と volumePercent を保護する
@property (nonatomic, readwrite) NSUInteger volumePercent;
- (void)renderIntoBufferList:(AudioBufferList *)bufferList frameCount:(UInt32)frameCount;
@end

static OSStatus MBAudioRenderCallback(void *refCon,
                                      AudioUnitRenderActionFlags *actionFlags,
                                      const AudioTimeStamp *timestamp,
                                      UInt32 busNumber,
                                      UInt32 frameCount,
                                      AudioBufferList * _Nullable bufferList) {
    if (bufferList != NULL) {
        [(__bridge MBAudioEngine *)refCon renderIntoBufferList:bufferList frameCount:frameCount];
    }
    return noErr;
}

@implementation MBAudioEngine {
    AudioUnit _Nullable _outputUnit;
}

- (instancetype)initWithVolumePercent:(NSUInteger)volumePercent {
    self = [super init];
    if (self) {
        _volumePercent = MIN(volumePercent, 100);
        _sampleBuffer = [NSMutableData data];
        _bufferLock = [[NSLock alloc] init];
    }
    return self;
}

- (instancetype)init {
    return [self initWithVolumePercent:50];
}

- (void)dealloc {
    [self disposeOutputUnit];
}

- (void)setVolumePercent:(NSUInteger)volumePercent {
    [self.bufferLock lock];
    _volumePercent = MIN(volumePercent, 100);
    [self.bufferLock unlock];
}

#pragma mark - MBAudioOutPort

- (void)enqueueSamples:(const int16_t *)samples count:(NSUInteger)count {
    if (samples == nil || count == 0) return;
    NSData *data = [NSData dataWithBytes:samples length:count * sizeof(int16_t)];
    // キューが積みすぎる場合は捨てさ(一定のレイテンシを保つ)
    [self pushSamples:data];
}

- (void)pushSamples:(NSData *)samples {
    if (samples.length == 0) return;
    [self.bufferLock lock];
    // 上限: 100 ms 分を超えたから切る
    NSUInteger maxBytes = (NSUInteger)(kOutputSampleRate * 0.2) * 2 * sizeof(int16_t);
    if (self.sampleBuffer.length > maxBytes) {
        NSUInteger excess = self.sampleBuffer.length - maxBytes;
        [self.sampleBuffer replaceBytesInRange:NSMakeRange(0, excess) withBytes:NULL length:0];
    }
    [self.sampleBuffer appendData:samples];
    [self.bufferLock unlock];
}

/// 出力フォーマット(float32 非インターリーブ 2ch)へ変換して詰める。不足分は無音にする
- (void)renderIntoBufferList:(AudioBufferList *)bufferList frameCount:(UInt32)frameCount {
    [self.bufferLock lock];
    const int16_t *source = (const int16_t *)self.sampleBuffer.bytes;
    NSUInteger framesToTake = MIN(self.sampleBuffer.length / (2 * sizeof(int16_t)), (NSUInteger)frameCount);
    float gain = (float)self.volumePercent / 100.0f / 32768.0f;
    for (UInt32 channel = 0; channel < bufferList->mNumberBuffers; channel++) {
        AudioBuffer *buffer = &bufferList->mBuffers[channel];
        float *output = (float *)buffer->mData;
        for (NSUInteger frame = 0; frame < frameCount; frame++) {
            output[frame] = frame < framesToTake ? source[frame * 2 + channel] * gain : 0.0f;
        }
        buffer->mDataByteSize = (UInt32)(frameCount * sizeof(float));
    }
    [self.sampleBuffer replaceBytesInRange:NSMakeRange(0, framesToTake * 2 * sizeof(int16_t))
                                 withBytes:NULL
                                    length:0];
    [self.bufferLock unlock];
}

#pragma mark - 出力デバイス

- (BOOL)start {
    if (_outputUnit != NULL) return YES;
    OSStatus status = [self openOutputUnit];
    if (status != noErr) {
        NSLog(@"音声出力を開始できません(OSStatus %d)", (int)status);
        [self disposeOutputUnit];
        return NO;
    }
    return YES;
}

- (OSStatus)openOutputUnit {
    AudioComponentDescription description = {
        .componentType = kAudioUnitType_Output,
        .componentSubType = kAudioUnitSubType_DefaultOutput,
        .componentManufacturer = kAudioUnitManufacturer_Apple,
    };
    AudioComponent component = AudioComponentFindNext(NULL, &description);
    if (component == NULL) return kAudioUnitErr_NoConnection;
    OSStatus status = AudioComponentInstanceNew(component, &_outputUnit);
    if (status != noErr) return status;

    // デバイスとのサンプルレート差は AudioUnit 側が変換する
    AudioStreamBasicDescription format = {
        .mSampleRate = kOutputSampleRate,
        .mFormatID = kAudioFormatLinearPCM,
        .mFormatFlags = (AudioFormatFlags)kAudioFormatFlagsNativeFloatPacked | kAudioFormatFlagIsNonInterleaved,
        .mBytesPerPacket = sizeof(float),
        .mFramesPerPacket = 1,
        .mBytesPerFrame = sizeof(float),
        .mChannelsPerFrame = 2,
        .mBitsPerChannel = 8 * sizeof(float),
    };
    status = AudioUnitSetProperty(_outputUnit, kAudioUnitProperty_StreamFormat,
                                  kAudioUnitScope_Input, 0, &format, sizeof(format));
    if (status != noErr) return status;

    AURenderCallbackStruct callback = { MBAudioRenderCallback, (__bridge void *)self };
    status = AudioUnitSetProperty(_outputUnit, kAudioUnitProperty_SetRenderCallback,
                                  kAudioUnitScope_Input, 0, &callback, sizeof(callback));
    if (status != noErr) return status;

    status = AudioUnitInitialize(_outputUnit);
    if (status != noErr) return status;
    return AudioOutputUnitStart(_outputUnit);
}

- (void)disposeOutputUnit {
    if (_outputUnit == NULL) return;
    AudioOutputUnitStop(_outputUnit);
    AudioUnitUninitialize(_outputUnit);
    AudioComponentInstanceDispose(_outputUnit);
    _outputUnit = NULL;
}

@end

NS_ASSUME_NONNULL_END
