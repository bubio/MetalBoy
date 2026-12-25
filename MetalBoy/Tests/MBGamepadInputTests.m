#import <XCTest/XCTest.h>
#import "MBGamepadInput.h"

NS_ASSUME_NONNULL_BEGIN

/// 実機のコントローラーを使わず、書き込み可能なスナップショットで割当を検証する
API_AVAILABLE(macos(10.15))
@interface MBGamepadInputTests : XCTestCase
@property (nonatomic, strong) GCController *controller; // gamepad からは weak 参照のため保持する
@property (nonatomic, strong) GCExtendedGamepad *pad;
@end

@implementation MBGamepadInputTests

- (void)setUp {
    [super setUp];
    self.controller = [GCController controllerWithExtendedGamepad];
    self.pad = self.controller.extendedGamepad;
}

- (void)assertButton:(GCControllerButtonInput *)input mapsTo:(MBButton)button {
    XCTAssertNotNil(input);
    [input setValue:1.0f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), MBButtonBit(button));
    [input setValue:0.0f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), 0u);
}

- (void)testFaceButtonsFollowGameBoyLayout {
    // 実機と同じく右側が A・左側が B になるよう、位置で割り当てる
    [self assertButton:self.pad.buttonB mapsTo:MBButtonA];
    [self assertButton:self.pad.buttonY mapsTo:MBButtonA];
    [self assertButton:self.pad.buttonA mapsTo:MBButtonB];
    [self assertButton:self.pad.buttonX mapsTo:MBButtonB];
}

- (void)testStartAndSelect {
    [self assertButton:self.pad.buttonMenu mapsTo:MBButtonStart];
    [self assertButton:self.pad.rightShoulder mapsTo:MBButtonStart];
    [self assertButton:self.pad.leftShoulder mapsTo:MBButtonSelect];
    if (self.pad.buttonOptions != nil) { // 持たないコントローラーもある
        [self assertButton:self.pad.buttonOptions mapsTo:MBButtonSelect];
    }
}

- (void)testDpadIncludingDiagonal {
    [self.pad.dpad setValueForXAxis:-1.0f yAxis:1.0f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), MBButtonBit(MBButtonLeft) | MBButtonBit(MBButtonUp));
    [self.pad.dpad setValueForXAxis:1.0f yAxis:-1.0f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), MBButtonBit(MBButtonRight) | MBButtonBit(MBButtonDown));
}

- (void)testLeftStickHasDeadZone {
    [self.pad.leftThumbstick setValueForXAxis:0.3f yAxis:-0.3f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), 0u);
    [self.pad.leftThumbstick setValueForXAxis:0.7f yAxis:-0.7f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), MBButtonBit(MBButtonRight) | MBButtonBit(MBButtonDown));
}

- (void)testDpadWinsOverStickSoOppositeDirectionsNeverOccur {
    // 実機の十字キーは左右同時押しができず、同時に届くと誤動作するゲームがある
    [self.pad.leftThumbstick setValueForXAxis:1.0f yAxis:0.0f];
    [self.pad.dpad setValueForXAxis:-1.0f yAxis:0.0f];
    XCTAssertEqual(MBPressedButtonsOfGamepad(self.pad), MBButtonBit(MBButtonLeft));
}

@end

NS_ASSUME_NONNULL_END
