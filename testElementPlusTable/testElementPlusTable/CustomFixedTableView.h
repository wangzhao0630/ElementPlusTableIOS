#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, CustomTableHeaderButtonType) {
    CustomTableHeaderButtonTypeNone,
    CustomTableHeaderButtonTypeQuestion,
    CustomTableHeaderButtonTypeSort,
    CustomTableHeaderButtonTypeCustom
};

typedef NS_ENUM(NSInteger, CustomTableSortDirection) {
    CustomTableSortDirectionNone,
    CustomTableSortDirectionAsc,
    CustomTableSortDirectionDesc
};

typedef NS_ENUM(NSInteger, CustomTableHeaderButtonSpacingType) {
    CustomTableHeaderButtonSpacingTypeText,
    CustomTableHeaderButtonSpacingTypeColumn
};

@interface CustomTableStyleConfig : NSObject
@property (nonatomic, strong) UIColor *bgColor;
@property (nonatomic, strong) UIColor *textColor;
@property (nonatomic, assign) CGFloat fontSize;
@property (nonatomic, assign) CGFloat height;
@property (nonatomic, assign) CGFloat separatorHeight;
@property (nonatomic, strong) UIColor *separatorColor;
@property (nonatomic, strong) UIColor *selectedBgColor;
@property (nonatomic, strong) UIColor *selectedTextColor;
@property (nonatomic, strong) UIColor *headerBgColor;
@property (nonatomic, strong) UIColor *headerTextColor;
@property (nonatomic, assign) CGFloat headerFontSize;
@property (nonatomic, assign) BOOL showRowSeparator;
@property (nonatomic, assign) BOOL showColumnSeparator;
@property (nonatomic, strong) UIColor *fixedColumnShadowColor;
@property (nonatomic, assign) CGFloat fixedColumnShadowOpacity;
@property (nonatomic, assign) CGFloat fixedColumnShadowRadius;
@property (nonatomic, assign) CGSize fixedColumnShadowOffset;
@property (nonatomic, assign) BOOL adaptiveFixedColumnShadowHeight;
@property (nonatomic, assign) BOOL fillBlankWhenDataNotEnough;
@property (nonatomic, strong) UIColor *headerButtonTintColor;
@property (nonatomic, assign) CGFloat headerButtonMargin;
@end

@interface CustomTableColumnConfig : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) CGFloat width;
@property (nonatomic, assign) BOOL isLeftFixed;
@property (nonatomic, assign) BOOL isRightFixed;
@property (nonatomic, assign) BOOL allowAutoWidth;
@property (nonatomic, assign) CustomTableHeaderButtonType headerButtonType;
@property (nonatomic, strong) UIImage *customHeaderButtonImage;
@property (nonatomic, assign) CustomTableSortDirection sortDirection;
@property (nonatomic, assign) CGFloat headerButtonWidth;
@property (nonatomic, assign) CGFloat headerButtonTextSpacing;
@property (nonatomic, assign) CGFloat headerButtonColumnSpacing;
@property (nonatomic, assign) CustomTableHeaderButtonSpacingType headerButtonSpacingType;
@property (nonatomic, assign) BOOL showHeaderButton;
@property (nonatomic, copy) UIView *(^headerViewCreator)(CustomTableColumnConfig *config, NSInteger columnIndex);
@property (nonatomic, copy) UIView *(^cellViewCreator)(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected);
@end

@protocol CustomFixedTableViewDelegate <NSObject>
- (void)customFixedTableView:(UIView *)tableView didSelectRowAtIndex:(NSInteger)rowIndex;
- (void)customFixedTableView:(UIView *)tableView didTapHeaderButtonAtColumn:(NSInteger)columnIndex buttonType:(CustomTableHeaderButtonType)buttonType sortDirection:(CustomTableSortDirection)sortDirection;
@end

@interface CustomFixedTableView : UIView
@property (nonatomic, weak) id<CustomFixedTableViewDelegate> delegate;
@property (nonatomic, strong) NSArray<CustomTableColumnConfig *> *columnConfigs;
@property (nonatomic, strong) NSArray<NSArray *> *dataSource;
@property (nonatomic, strong) CustomTableStyleConfig *styleConfig;
@property (nonatomic, assign) NSInteger selectedRowIndex;
@property (nonatomic, strong) UIScrollView *contentScrollView;
- (void)reloadData;
- (void)selectRowAtIndex:(NSInteger)index animated:(BOOL)animated;
@end
