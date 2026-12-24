#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// ターミナルの `open` から起動された場合に、標準出力・標準エラーをそのターミナルへつなぐ。
/// 直接起動、Finder からの起動、出力先が指定済みの場合は何もしない。
void MBAttachOutputToLaunchingTerminal(void);

NS_ASSUME_NONNULL_END
