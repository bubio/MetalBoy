#import "MBInputMixer.h"

NS_ASSUME_NONNULL_BEGIN

@interface MBInputMixer ()
@property (nonatomic, strong) id<MBInputPort> port;
/// 入力元 → 押下中の MBButtonSet。何も押していない入力元は持たない
@property (nonatomic, strong) NSMapTable<id<NSObject>, NSNumber *> *buttonsBySource;
@end

@implementation MBInputMixer

- (instancetype)initWithPort:(id<MBInputPort>)port {
    self = [super init];
    if (self) {
        _port = port;
        _buttonsBySource = [NSMapTable strongToStrongObjectsMapTable];
    }
    return self;
}

- (MBButtonSet)combinedButtons {
    MBButtonSet combined = 0;
    for (NSNumber *buttons in self.buttonsBySource.objectEnumerator) {
        combined |= buttons.unsignedIntValue;
    }
    return combined;
}

- (BOOL)setPressedButtons:(MBButtonSet)buttons forSource:(id<NSObject>)source {
    if ([self.buttonsBySource objectForKey:source].unsignedIntValue == buttons) return NO;

    MBButtonSet before = [self combinedButtons];
    if (buttons == 0) {
        [self.buttonsBySource removeObjectForKey:source];
    } else {
        [self.buttonsBySource setObject:@(buttons) forKey:source];
    }
    MBButtonSet after = [self combinedButtons];

    for (MBButton button = MBButtonUp; button <= MBButtonSelect; button++) {
        MBButtonSet bit = MBButtonBit(button);
        if ((before ^ after) & bit) {
            [self.port setButton:button pressed:(after & bit) != 0];
        }
    }
    return YES;
}

- (void)setButton:(MBButton)button pressed:(BOOL)pressed forSource:(id<NSObject>)source {
    MBButtonSet buttons = [self.buttonsBySource objectForKey:source].unsignedIntValue;
    if (pressed) {
        buttons |= MBButtonBit(button);
    } else {
        buttons &= ~MBButtonBit(button);
    }
    [self setPressedButtons:buttons forSource:source];
}

@end

NS_ASSUME_NONNULL_END
