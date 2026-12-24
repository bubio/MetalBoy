#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class MBLaunchOptions;

/// CLI 引数契約の解析。範囲外は既定値への
/// フォールバックを行わず必ずエラーで失敗する。
/// 許容形式: `[--scale N] [--volume P] <rom-path>`。オプション/位置引数の
/// 順序は不問。同一オプションの重複は最後の値を採用(テスト容易性の既定動作)。
@interface MBOptionParser : NSObject

typedef NS_ENUM(NSUInteger, MBParserFailure) {
    MBParserFailureUsage                 = 1, // 使い方
    MBParserFailureOptionOutOfRange      = 2,
    MBParserFailureROMNotSpecified       = 3,
    MBParserFailureTooManyPositional     = 4,
    MBParserFailureUnknownOption         = 5,
    MBParserFailureMissingOptionValue    = 6,
};

- (nullable MBLaunchOptions *)parseArguments:(NSArray<NSString *> *)arguments
                                       error:(NSError *_Nullable *_Nullable)error;

/// `--help` / `-h` が含まれるか。他の引数に誤りがあってもヘルプを優先する。
+ (BOOL)argumentsRequestHelp:(NSArray<NSString *> *)arguments;

/// バージョンと使用法の説明(ヘルプと引数エラーで共用)
- (NSString *)usageTextWithVersion:(NSString *)version;

@end

NS_ASSUME_NONNULL_END
