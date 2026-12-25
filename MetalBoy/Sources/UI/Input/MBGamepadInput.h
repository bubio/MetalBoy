#import <Foundation/Foundation.h>
#import <GameController/GameController.h>
#import "MBInputMixer.h"

NS_ASSUME_NONNULL_BEGIN

/// コントローラーの現在の状態を Game Boy のボタンへ変換する(割当は固定)。
FOUNDATION_EXPORT MBButtonSet MBPressedButtonsOfGamepad(GCExtendedGamepad *gamepad);

/// 接続中のすべてのゲームコントローラーの入力を mixer へ渡す。起動後の接続・切断にも追従する。
@interface MBGamepadInput : NSObject

- (instancetype)initWithMixer:(MBInputMixer *)mixer NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

/// 監視を開始する。メインスレッドで 1 回だけ呼ぶ
- (void)start;

@end

NS_ASSUME_NONNULL_END
