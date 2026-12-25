#import <XCTest/XCTest.h>
#import "MBInputMixer.h"

NS_ASSUME_NONNULL_BEGIN

/// 受け取った通知を「ボタン番号:押下」の文字列で記録する
@interface MBRecordingInputPort : NSObject <MBInputPort>
@property (nonatomic, readonly) NSMutableArray<NSString *> *events;
@end

@implementation MBRecordingInputPort
- (instancetype)init {
    self = [super init];
    if (self) _events = [NSMutableArray array];
    return self;
}
- (void)setButton:(MBButton)button pressed:(BOOL)pressed {
    [self.events addObject:[NSString stringWithFormat:@"%lu:%d", (unsigned long)button, pressed]];
}
@end

static NSString *Event(MBButton button, BOOL pressed) {
    return [NSString stringWithFormat:@"%lu:%d", (unsigned long)button, pressed];
}

@interface MBInputMixerTests : XCTestCase
@property (nonatomic, strong) MBRecordingInputPort *port;
@property (nonatomic, strong) MBInputMixer *mixer;
@end

@implementation MBInputMixerTests

- (void)setUp {
    [super setUp];
    self.port = [[MBRecordingInputPort alloc] init];
    self.mixer = [[MBInputMixer alloc] initWithPort:self.port];
}

- (void)testForwardsOnlyChangesOfASource {
    XCTAssertTrue([self.mixer setPressedButtons:MBButtonBit(MBButtonA) | MBButtonBit(MBButtonLeft) forSource:@"pad"]);
    XCTAssertFalse([self.mixer setPressedButtons:MBButtonBit(MBButtonA) | MBButtonBit(MBButtonLeft) forSource:@"pad"]);
    XCTAssertTrue([self.mixer setPressedButtons:MBButtonBit(MBButtonA) forSource:@"pad"]);
    NSArray *expected = @[Event(MBButtonLeft, YES), Event(MBButtonA, YES), Event(MBButtonLeft, NO)];
    XCTAssertEqualObjects(self.port.events, expected);
}

- (void)testKeyRepeatIsNotForwarded {
    [self.mixer setButton:MBButtonA pressed:YES forSource:@"keyboard"];
    [self.mixer setButton:MBButtonA pressed:YES forSource:@"keyboard"];
    [self.mixer setButton:MBButtonA pressed:NO forSource:@"keyboard"];
    NSArray *expected = @[Event(MBButtonA, YES), Event(MBButtonA, NO)];
    XCTAssertEqualObjects(self.port.events, expected);
}

- (void)testButtonStaysPressedUntilEverySourceReleasesIt {
    [self.mixer setButton:MBButtonA pressed:YES forSource:@"keyboard"];
    [self.mixer setPressedButtons:MBButtonBit(MBButtonA) forSource:@"pad"];
    [self.mixer setPressedButtons:0 forSource:@"pad"];
    XCTAssertEqualObjects(self.port.events, @[Event(MBButtonA, YES)], "キーボードが押している間は離さない");
    [self.mixer setButton:MBButtonA pressed:NO forSource:@"keyboard"];
    XCTAssertEqualObjects(self.port.events.lastObject, Event(MBButtonA, NO));
}

@end

NS_ASSUME_NONNULL_END
