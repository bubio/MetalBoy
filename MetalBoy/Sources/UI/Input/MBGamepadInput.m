#import "MBGamepadInput.h"
#import <AppKit/AppKit.h>
#import <IOKit/pwr_mgt/IOPMLib.h>

NS_ASSUME_NONNULL_BEGIN

/// 左スティックを倒したとみなす量。斜め(各軸 約 0.7)が確実に入る値にする
static const float kStickThreshold = 0.5f;

/// 1 軸分の方向。十字キーを優先し、左右(上下)の同時押しを作らない
static MBButtonSet MBAxisButtons(GCControllerButtonInput *negativeInput, GCControllerButtonInput *positiveInput,
                                 float stick, MBButton negative, MBButton positive) {
    if (negativeInput.pressed) return MBButtonBit(negative);
    if (positiveInput.pressed) return MBButtonBit(positive);
    if (stick <= -kStickThreshold) return MBButtonBit(negative);
    if (stick >= kStickThreshold) return MBButtonBit(positive);
    return 0;
}

MBButtonSet MBPressedButtonsOfGamepad(GCExtendedGamepad *gamepad) {
    GCControllerDirectionPad *dpad = gamepad.dpad;
    GCControllerDirectionPad *stick = gamepad.leftThumbstick;
    MBButtonSet buttons = MBAxisButtons(dpad.left, dpad.right, stick.xAxis.value, MBButtonLeft, MBButtonRight)
                        | MBAxisButtons(dpad.down, dpad.up, stick.yAxis.value, MBButtonDown, MBButtonUp);

    // GameController の A / B / X / Y は 下 / 右 / 左 / 上。実機の並び(左が B・右が A)に位置で合わせる
    if (gamepad.buttonB.pressed || gamepad.buttonY.pressed) buttons |= MBButtonBit(MBButtonA);
    if (gamepad.buttonA.pressed || gamepad.buttonX.pressed) buttons |= MBButtonBit(MBButtonB);

    // Menu / Options は 10.15 以降の API で、Options を持たない機種もあるため L / R にも割り当てる
    BOOL start = gamepad.rightShoulder.pressed;
    BOOL select = gamepad.leftShoulder.pressed;
    if (@available(macOS 10.15, *)) {
        start = start || gamepad.buttonMenu.pressed;
        select = select || gamepad.buttonOptions.pressed;
    }
    if (start) buttons |= MBButtonBit(MBButtonStart);
    if (select) buttons |= MBButtonBit(MBButtonSelect);
    return buttons;
}

@interface MBGamepadInput ()
@property (nonatomic, strong) MBInputMixer *mixer;
@property (nonatomic) IOPMAssertionID userActivity;
@end

@implementation MBGamepadInput

- (instancetype)initWithMixer:(MBInputMixer *)mixer {
    self = [super init];
    if (self) {
        _mixer = mixer;
        _userActivity = kIOPMNullAssertionID;
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)start {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(controllerDidConnect:) name:GCControllerDidConnectNotification object:nil];
    [center addObserver:self selector:@selector(controllerDidDisconnect:) name:GCControllerDidDisconnectNotification object:nil];
    [center addObserver:self selector:@selector(applicationDidResignActive:) name:NSApplicationDidResignActiveNotification object:nil];
    for (GCController *controller in [GCController controllers]) {
        [self attachController:controller];
    }
}

- (void)attachController:(GCController *)controller {
    GCExtendedGamepad *gamepad = controller.extendedGamepad;
    if (gamepad == nil) return; // ボタンの足りないリモコン類は対象外

    if (@available(macOS 11.0, *)) {
        // 既定では長押しのスクリーンショット等の判定が入り、Start / Select が遅れるか届かない
        gamepad.buttonMenu.preferredSystemGestureState = GCSystemGestureStateDisabled;
        gamepad.buttonOptions.preferredSystemGestureState = GCSystemGestureStateDisabled;
    }
    __weak MBGamepadInput *weakSelf = self;
    __weak GCController *weakController = controller;
    // ハンドラーは GCController の既定(メインキュー)で呼ばれる
    gamepad.valueChangedHandler = ^(GCExtendedGamepad *changed, GCControllerElement *element) {
        (void)element;
        GCController *source = weakController;
        if (source != nil) [weakSelf gamepad:changed didChangeForController:source];
    };
}

- (void)gamepad:(GCExtendedGamepad *)gamepad didChangeForController:(GCController *)controller {
    // macOS 11.3 より前は、他のアプリの使用中にも入力が届く
    if (!NSApp.active) return;
    if ([self.mixer setPressedButtons:MBPressedButtonsOfGamepad(gamepad) forSource:controller]) {
        // コントローラーの操作だけではスリープまでの時間が延びないため、キー入力と同じ扱いにする
        IOPMAssertionDeclareUserActivity(CFSTR("MetalBoy gamepad input"), kIOPMUserActiveLocal, &_userActivity);
    }
}

#pragma mark - 通知

- (void)controllerDidConnect:(NSNotification *)notification {
    [self attachController:notification.object];
}

- (void)controllerDidDisconnect:(NSNotification *)notification {
    GCController *controller = notification.object;
    controller.extendedGamepad.valueChangedHandler = nil;
    [self.mixer setPressedButtons:0 forSource:controller];
}

/// 非アクティブの間はボタンを離しても通知が来ず、押したままになるので解放しておく
- (void)applicationDidResignActive:(NSNotification *)notification {
    (void)notification;
    for (GCController *controller in [GCController controllers]) {
        [self.mixer setPressedButtons:0 forSource:controller];
    }
}

@end

NS_ASSUME_NONNULL_END
