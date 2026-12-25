#import <Foundation/Foundation.h>
#import "MBPorts.h"

NS_ASSUME_NONNULL_BEGIN

/// 同時に押されているボタンの集合。bit 位置は MBButton の値
typedef uint32_t MBButtonSet;

static inline MBButtonSet MBButtonBit(MBButton button) {
    return (MBButtonSet)1 << button;
}

/// キーボードや複数のコントローラーの押下状態を合成し、変化したボタンだけを port へ通知する。
/// どれか 1 つの入力元が押している間は押下を保つ。呼び出しは 1 スレッド(UI 層ではメイン)に限る。
@interface MBInputMixer : NSObject

- (instancetype)initWithPort:(id<MBInputPort>)port NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

/// source の押下状態をまとめて置き換える(0 で全解放)。source の状態が変わったら YES。
- (BOOL)setPressedButtons:(MBButtonSet)buttons forSource:(id<NSObject>)source;

/// source のボタン 1 つだけを変更する
- (void)setButton:(MBButton)button pressed:(BOOL)pressed forSource:(id<NSObject>)source;

@end

NS_ASSUME_NONNULL_END
