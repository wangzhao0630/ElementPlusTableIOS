#import "CustomFixedTableView.h"
#import "MJRefresh/MJRefresh.h"

@interface CustomFixedTableView () <UIScrollViewDelegate>
@property (nonatomic, strong) UIView *headerContainer;
@property (nonatomic, strong) UIScrollView *middleHorizontalScroll;
@property (nonatomic, strong) UIScrollView *middleHeaderScroll;

@property (nonatomic, strong) UIView *leftContainer;
@property (nonatomic, strong) UIView *rightContainer;
@property (nonatomic, strong) UIView *leftHeader;
@property (nonatomic, strong) UIView *rightHeader;

@property (nonatomic, assign) CGFloat fixedVisibleWidth;
@property (nonatomic, assign) CGFloat leftFixedWidth;
@property (nonatomic, assign) CGFloat rightFixedWidth;
@property (nonatomic, assign) CGFloat middleTotalWidth;
@property (nonatomic, assign) CGFloat headerHeight;
@property (nonatomic, assign) CGFloat cellHeight;
@property (nonatomic, assign) CGFloat totalContentHeight;

@property (nonatomic, strong) NSMutableDictionary *headerButtonCache;
@end

@implementation CustomFixedTableView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.clipsToBounds = YES;
        self.layer.masksToBounds = YES;
        
        self.headerHeight = 44;
        self.cellHeight = 44;
        self.fixedVisibleWidth = frame.size.width;
        
        [self setupDefaultConfig];
        [self setupUI];
        self.selectedRowIndex = -1;
        self.headerButtonCache = [NSMutableDictionary dictionary];
    }
    return self;
}

- (void)setupDefaultConfig {
    self.styleConfig = [CustomTableStyleConfig new];
    self.styleConfig.bgColor = [UIColor whiteColor];
    self.styleConfig.textColor = [UIColor blackColor];
    self.styleConfig.fontSize = 14;
    self.styleConfig.height = 44;
    self.styleConfig.separatorHeight = 0.5;
    self.styleConfig.separatorColor = [UIColor lightGrayColor];
    self.styleConfig.selectedBgColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1];
    self.styleConfig.selectedTextColor = [UIColor systemBlueColor];
    self.styleConfig.headerBgColor = [UIColor colorWithWhite:0.95 alpha:1.0];
    self.styleConfig.headerTextColor = [UIColor darkGrayColor];
    self.styleConfig.headerFontSize = 15;
    self.styleConfig.showRowSeparator = YES;
    self.styleConfig.showColumnSeparator = YES;
    self.styleConfig.fixedColumnShadowColor = [UIColor blackColor];
    self.styleConfig.fixedColumnShadowOpacity = 0.1;
    self.styleConfig.fixedColumnShadowRadius = 6;
    self.styleConfig.fixedColumnShadowOffset = CGSizeMake(4, 0);
    self.styleConfig.adaptiveFixedColumnShadowHeight = YES;
    self.styleConfig.fillBlankWhenDataNotEnough = YES;
    self.styleConfig.headerButtonTintColor = [UIColor darkGrayColor];
    self.styleConfig.headerButtonMargin = 5;
}

- (void)setupUI {
    // 1. 表头容器
    self.headerContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.fixedVisibleWidth, self.headerHeight)];
    self.headerContainer.backgroundColor = self.styleConfig.headerBgColor;
    self.headerContainer.clipsToBounds = NO;
    self.headerContainer.userInteractionEnabled = YES;
    self.headerContainer.layer.zPosition = 100;
    [self addSubview:self.headerContainer];
    
    // 中间表头滚动容器
    self.middleHeaderScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.middleHeaderScroll.showsHorizontalScrollIndicator = NO;
    self.middleHeaderScroll.showsVerticalScrollIndicator = NO;
    self.middleHeaderScroll.scrollEnabled = YES;
    self.middleHeaderScroll.bounces = YES;
    self.middleHeaderScroll.delegate = self;
    [self.headerContainer addSubview:self.middleHeaderScroll];
    
    // 2. 垂直滚动容器
    self.contentScrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, self.headerHeight, self.fixedVisibleWidth, self.bounds.size.height - self.headerHeight)];
    self.contentScrollView.delegate = self;
    self.contentScrollView.showsVerticalScrollIndicator = YES;
    self.contentScrollView.showsHorizontalScrollIndicator = NO;
    self.contentScrollView.bounces = YES;
    self.contentScrollView.alwaysBounceVertical = YES;
    self.contentScrollView.clipsToBounds = NO;
    [self addSubview:self.contentScrollView];
    
    // 3. 中间水平滚动容器
    self.middleHorizontalScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.middleHorizontalScroll.showsHorizontalScrollIndicator = YES;
    self.middleHorizontalScroll.showsVerticalScrollIndicator = NO;
    self.middleHorizontalScroll.bounces = YES;
    self.middleHorizontalScroll.scrollEnabled = YES;
    self.middleHorizontalScroll.alwaysBounceVertical = NO;
    self.middleHorizontalScroll.delegate = self;
    [self.contentScrollView addSubview:self.middleHorizontalScroll];
    
    // 监听横向滚动
    [self.middleHorizontalScroll addObserver:self forKeyPath:@"contentOffset" options:NSKeyValueObservingOptionNew context:nil];
}

- (void)calculateColumnWidths {
    self.leftFixedWidth = 0;
    self.rightFixedWidth = 0;
    self.middleTotalWidth = 0;
    
    NSMutableArray *middleColumnConfigs = [NSMutableArray array];
    CGFloat middleOriginalTotalWidth = 0;
    
    for (CustomTableColumnConfig *config in self.columnConfigs) {
        if (config.isLeftFixed) {
            self.leftFixedWidth += config.width;
        } else if (config.isRightFixed) {
            self.rightFixedWidth += config.width;
        } else {
            [middleColumnConfigs addObject:config];
            middleOriginalTotalWidth += config.width;
        }
    }
    
    CGFloat middleScrollAvailableWidth = self.fixedVisibleWidth - self.leftFixedWidth - self.rightFixedWidth;
    if (middleScrollAvailableWidth < 0) middleScrollAvailableWidth = 0;
    
    if (middleOriginalTotalWidth < middleScrollAvailableWidth && middleColumnConfigs.count > 0) {
        CGFloat remainingWidth = middleScrollAvailableWidth - middleOriginalTotalWidth;
        CGFloat perColumnExtra = remainingWidth / middleColumnConfigs.count;
        
        self.middleTotalWidth = middleScrollAvailableWidth;
        for (CustomTableColumnConfig *config in middleColumnConfigs) {
            config.width += perColumnExtra;
        }
    } else {
        self.middleTotalWidth = middleOriginalTotalWidth;
    }
}

- (void)buildHeader {
    [self.headerContainer.subviews enumerateObjectsUsingBlock:^(UIView * _Nonnull v, NSUInteger idx, BOOL * _Nonnull stop) {
        if (v != self.middleHeaderScroll) [v removeFromSuperview];
    }];
    [self.headerButtonCache removeAllObjects];
    
    CGFloat middleHeaderWidth = self.fixedVisibleWidth - self.leftFixedWidth - self.rightFixedWidth;
    if (middleHeaderWidth < 0) middleHeaderWidth = 0;
    self.middleHeaderScroll.frame = CGRectMake(self.leftFixedWidth, 0, middleHeaderWidth, self.headerHeight);
    self.middleHeaderScroll.contentSize = CGSizeMake(self.middleTotalWidth, self.headerHeight);
    [self.middleHeaderScroll.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    
    // 左固定表头
    self.leftHeader = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.leftFixedWidth, self.headerHeight)];
    self.leftHeader.backgroundColor = self.styleConfig.headerBgColor;
    self.leftHeader.layer.shadowColor = self.styleConfig.fixedColumnShadowColor.CGColor;
    self.leftHeader.layer.shadowOpacity = self.styleConfig.fixedColumnShadowOpacity;
    self.leftHeader.layer.shadowRadius = self.styleConfig.fixedColumnShadowRadius;
    self.leftHeader.layer.shadowOffset = self.styleConfig.fixedColumnShadowOffset;
    [self.headerContainer addSubview:self.leftHeader];
    
    CGFloat x = 0;
    NSInteger columnIndex = 0;
    for (CustomTableColumnConfig *config in self.columnConfigs) {
        if (config.isLeftFixed) {
            // 优先使用自定义表头视图
            UIView *headerView = nil;
            if (config.headerViewCreator) {
                headerView = config.headerViewCreator(config, columnIndex);
                headerView.frame = CGRectMake(x, 0, config.width, self.headerHeight);
            } else {
                // 默认表头
                headerView = [[UIView alloc] initWithFrame:CGRectMake(x, 0, config.width, self.headerHeight)];
                headerView.backgroundColor = self.styleConfig.headerBgColor;
                
                UILabel *label = [[UILabel alloc] initWithFrame:headerView.bounds];
                label.text = config.title;
                label.textColor = self.styleConfig.headerTextColor;
                label.font = [UIFont boldSystemFontOfSize:self.styleConfig.headerFontSize];
                label.textAlignment = NSTextAlignmentCenter;
                [headerView addSubview:label];
            }
            [self.leftHeader addSubview:headerView];
            
            // 添加表头按钮
            [self addHeaderButtonToView:headerView columnIndex:columnIndex config:config xOffset:x];
            
            x += config.width;
        }
        columnIndex++;
    }
    
    // 中间表头
    UIView *middleHeader = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.middleTotalWidth, self.headerHeight)];
    middleHeader.backgroundColor = self.styleConfig.headerBgColor;
    x = 0;
    columnIndex = 0;
    for (CustomTableColumnConfig *config in self.columnConfigs) {
        if (!config.isLeftFixed && !config.isRightFixed) {
            // 优先使用自定义表头视图
            UIView *headerView = nil;
            if (config.headerViewCreator) {
                headerView = config.headerViewCreator(config, columnIndex);
                headerView.frame = CGRectMake(x, 0, config.width, self.headerHeight);
            } else {
                // 默认表头
                headerView = [[UIView alloc] initWithFrame:CGRectMake(x, 0, config.width, self.headerHeight)];
                headerView.backgroundColor = self.styleConfig.headerBgColor;
                
                UILabel *label = [[UILabel alloc] initWithFrame:headerView.bounds];
                label.text = config.title;
                label.textColor = self.styleConfig.headerTextColor;
                label.font = [UIFont boldSystemFontOfSize:self.styleConfig.headerFontSize];
                label.textAlignment = NSTextAlignmentCenter;
                [headerView addSubview:label];
            }
            [middleHeader addSubview:headerView];
            
            // 添加表头按钮
            [self addHeaderButtonToView:headerView columnIndex:columnIndex config:config xOffset:x];
            
            x += config.width;
        }
        columnIndex++;
    }
    [self.middleHeaderScroll addSubview:middleHeader];
    
    // 右固定表头
    self.rightHeader = [[UIView alloc] initWithFrame:CGRectMake(self.fixedVisibleWidth - self.rightFixedWidth, 0, self.rightFixedWidth, self.headerHeight)];
    self.rightHeader.backgroundColor = self.styleConfig.headerBgColor;
    self.rightHeader.layer.shadowColor = self.styleConfig.fixedColumnShadowColor.CGColor;
    self.rightHeader.layer.shadowOpacity = self.styleConfig.fixedColumnShadowOpacity;
    self.rightHeader.layer.shadowRadius = self.styleConfig.fixedColumnShadowRadius;
    self.rightHeader.layer.shadowOffset = CGSizeMake(-self.styleConfig.fixedColumnShadowOffset.width, 0);
    [self.headerContainer addSubview:self.rightHeader];
    
    x = 0;
    columnIndex = 0;
    for (CustomTableColumnConfig *config in self.columnConfigs) {
        if (config.isRightFixed) {
            // 优先使用自定义表头视图
            UIView *headerView = nil;
            if (config.headerViewCreator) {
                headerView = config.headerViewCreator(config, columnIndex);
                headerView.frame = CGRectMake(x, 0, config.width, self.headerHeight);
            } else {
                // 默认表头
                headerView = [[UIView alloc] initWithFrame:CGRectMake(x, 0, config.width, self.headerHeight)];
                headerView.backgroundColor = self.styleConfig.headerBgColor;
                
                UILabel *label = [[UILabel alloc] initWithFrame:headerView.bounds];
                label.text = config.title;
                label.textColor = self.styleConfig.headerTextColor;
                label.font = [UIFont boldSystemFontOfSize:self.styleConfig.headerFontSize];
                label.textAlignment = NSTextAlignmentCenter;
                [headerView addSubview:label];
            }
            [self.rightHeader addSubview:headerView];
            
            // 添加表头按钮
            [self addHeaderButtonToView:headerView columnIndex:columnIndex config:config xOffset:x];
            
            x += config.width;
        }
        columnIndex++;
    }
    
    // 表头分割线
    if (self.styleConfig.showRowSeparator) {
        UIView *bottomLine = [[UIView alloc] initWithFrame:CGRectMake(0, self.headerHeight - self.styleConfig.separatorHeight, self.fixedVisibleWidth, self.styleConfig.separatorHeight)];
        bottomLine.backgroundColor = self.styleConfig.separatorColor;
        [self.headerContainer addSubview:bottomLine];
    }
}

- (void)buildContent {
    [self.leftContainer removeFromSuperview];
    [self.rightContainer removeFromSuperview];
    [self.middleHorizontalScroll.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    
    self.totalContentHeight = self.dataSource.count * self.cellHeight;
    CGFloat contentScrollViewHeight = self.contentScrollView.bounds.size.height;
    CGFloat middleScrollHeight = MAX(self.totalContentHeight, contentScrollViewHeight);
    CGFloat middleScrollWidth = self.fixedVisibleWidth - self.leftFixedWidth - self.rightFixedWidth;
    
    self.middleHorizontalScroll.frame = CGRectMake(self.leftFixedWidth, 0, middleScrollWidth, middleScrollHeight);
    self.middleHorizontalScroll.contentSize = CGSizeMake(self.middleTotalWidth, self.totalContentHeight);
    
    UIView *middleContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.middleTotalWidth, self.totalContentHeight)];
    middleContainer.backgroundColor = self.styleConfig.bgColor;
    [self.middleHorizontalScroll addSubview:middleContainer];
    
    // 左固定列容器
    self.leftContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.leftFixedWidth, middleScrollHeight)];
    self.leftContainer.backgroundColor = self.styleConfig.bgColor;
    self.leftContainer.layer.shadowColor = self.styleConfig.fixedColumnShadowColor.CGColor;
    self.leftContainer.layer.shadowOpacity = self.styleConfig.fixedColumnShadowOpacity;
    self.leftContainer.layer.shadowRadius = self.styleConfig.fixedColumnShadowRadius;
    self.leftContainer.layer.shadowOffset = self.styleConfig.fixedColumnShadowOffset;
    if (self.styleConfig.adaptiveFixedColumnShadowHeight) {
        CGRect shadowRect = self.leftContainer.bounds;
        shadowRect.size.height = self.totalContentHeight;
        self.leftContainer.layer.shadowPath = [UIBezierPath bezierPathWithRect:shadowRect].CGPath;
    }
    [self.contentScrollView addSubview:self.leftContainer];
    
    // 右固定列容器
    self.rightContainer = [[UIView alloc] initWithFrame:CGRectMake(self.fixedVisibleWidth - self.rightFixedWidth, 0, self.rightFixedWidth, middleScrollHeight)];
    self.rightContainer.backgroundColor = self.styleConfig.bgColor;
    self.rightContainer.layer.shadowColor = self.styleConfig.fixedColumnShadowColor.CGColor;
    self.rightContainer.layer.shadowOpacity = self.styleConfig.fixedColumnShadowOpacity;
    self.rightContainer.layer.shadowRadius = self.styleConfig.fixedColumnShadowRadius;
    self.rightContainer.layer.shadowOffset = CGSizeMake(-self.styleConfig.fixedColumnShadowOffset.width, 0);
    if (self.styleConfig.adaptiveFixedColumnShadowHeight) {
        CGRect shadowRect = self.rightContainer.bounds;
        shadowRect.size.height = self.totalContentHeight;
        self.rightContainer.layer.shadowPath = [UIBezierPath bezierPathWithRect:shadowRect].CGPath;
    }
    [self.contentScrollView addSubview:self.rightContainer];
    
    // 绘制单元格
    for (NSInteger i = 0; i < self.dataSource.count; i++) {
        CGFloat y = i * self.cellHeight;
        NSArray *rowData = self.dataSource[i];
        BOOL isSelected = (i == self.selectedRowIndex);
        
        // 左固定列单元格
        CGFloat x = 0;
        NSInteger columnIndex = 0;
        for (CustomTableColumnConfig *config in self.columnConfigs) {
            if (config.isLeftFixed) {
                // 优先使用自定义Cell视图
                UIView *cellView = nil;
                if (config.cellViewCreator) {
                    cellView = config.cellViewCreator(config, rowData, i, isSelected);
                    cellView.frame = CGRectMake(x, y, config.width, self.cellHeight);
                } else {
                    // 默认Cell
                    cellView = [[UIView alloc] initWithFrame:CGRectMake(x, y, config.width, self.cellHeight)];
                    cellView.backgroundColor = isSelected ? self.styleConfig.selectedBgColor : self.styleConfig.bgColor;
                    
                    NSInteger colIndex = [self.columnConfigs indexOfObject:config];
                    id cellData = colIndex < rowData.count ? rowData[colIndex] : @"";
                    UILabel *label = [[UILabel alloc] initWithFrame:cellView.bounds];
                    label.text = [NSString stringWithFormat:@"%@", cellData];
                    label.textColor = isSelected ? self.styleConfig.selectedTextColor : self.styleConfig.textColor;
                    label.font = [UIFont systemFontOfSize:self.styleConfig.fontSize];
                    label.textAlignment = NSTextAlignmentCenter;
                    [cellView addSubview:label];
                }
                
                cellView.tag = i;
                cellView.userInteractionEnabled = YES;
                [cellView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCellTapped:)]];
                [self.leftContainer addSubview:cellView];
                
                x += config.width;
            }
            columnIndex++;
        }
        
        // 中间列单元格
        x = 0;
        columnIndex = 0;
        for (CustomTableColumnConfig *config in self.columnConfigs) {
            if (!config.isLeftFixed && !config.isRightFixed) {
                // 优先使用自定义Cell视图
                UIView *cellView = nil;
                if (config.cellViewCreator) {
                    cellView = config.cellViewCreator(config, rowData, i, isSelected);
                    cellView.frame = CGRectMake(x, y, config.width, self.cellHeight);
                } else {
                    // 默认Cell
                    cellView = [[UIView alloc] initWithFrame:CGRectMake(x, y, config.width, self.cellHeight)];
                    cellView.backgroundColor = isSelected ? self.styleConfig.selectedBgColor : self.styleConfig.bgColor;
                    
                    NSInteger colIndex = [self.columnConfigs indexOfObject:config];
                    id cellData = colIndex < rowData.count ? rowData[colIndex] : @"";
                    UILabel *label = [[UILabel alloc] initWithFrame:cellView.bounds];
                    label.text = [NSString stringWithFormat:@"%@", cellData];
                    label.textColor = isSelected ? self.styleConfig.selectedTextColor : self.styleConfig.textColor;
                    label.font = [UIFont systemFontOfSize:self.styleConfig.fontSize];
                    label.textAlignment = NSTextAlignmentCenter;
                    [cellView addSubview:label];
                }
                
                cellView.tag = i;
                cellView.userInteractionEnabled = YES;
                [cellView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCellTapped:)]];
                [middleContainer addSubview:cellView];
                
                x += config.width;
            }
            columnIndex++;
        }
        
        // 右固定列单元格
        x = 0;
        columnIndex = 0;
        for (CustomTableColumnConfig *config in self.columnConfigs) {
            if (config.isRightFixed) {
                // 优先使用自定义Cell视图
                UIView *cellView = nil;
                if (config.cellViewCreator) {
                    cellView = config.cellViewCreator(config, rowData, i, isSelected);
                    cellView.frame = CGRectMake(x, y, config.width, self.cellHeight);
                } else {
                    // 默认Cell
                    cellView = [[UIView alloc] initWithFrame:CGRectMake(x, y, config.width, self.cellHeight)];
                    cellView.backgroundColor = isSelected ? self.styleConfig.selectedBgColor : self.styleConfig.bgColor;
                    
                    NSInteger colIndex = [self.columnConfigs indexOfObject:config];
                    id cellData = colIndex < rowData.count ? rowData[colIndex] : @"";
                    UILabel *label = [[UILabel alloc] initWithFrame:cellView.bounds];
                    label.text = [NSString stringWithFormat:@"%@", cellData];
                    label.textColor = isSelected ? self.styleConfig.selectedTextColor : self.styleConfig.textColor;
                    label.font = [UIFont systemFontOfSize:self.styleConfig.fontSize];
                    label.textAlignment = NSTextAlignmentCenter;
                    [cellView addSubview:label];
                }
                
                cellView.tag = i;
                cellView.userInteractionEnabled = YES;
                [cellView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCellTapped:)]];
                [self.rightContainer addSubview:cellView];
                
                x += config.width;
            }
            columnIndex++;
        }
        
        // 行分割线
        if (self.styleConfig.showRowSeparator) {
            UIView *rowLine = [[UIView alloc] initWithFrame:CGRectMake(0, y + self.cellHeight - self.styleConfig.separatorHeight, self.leftFixedWidth, self.styleConfig.separatorHeight)];
            rowLine.backgroundColor = self.styleConfig.separatorColor;
            [self.leftContainer addSubview:rowLine];
            
            rowLine = [[UIView alloc] initWithFrame:CGRectMake(0, y + self.cellHeight - self.styleConfig.separatorHeight, self.middleTotalWidth, self.styleConfig.separatorHeight)];
            rowLine.backgroundColor = self.styleConfig.separatorColor;
            [middleContainer addSubview:rowLine];
            
            rowLine = [[UIView alloc] initWithFrame:CGRectMake(0, y + self.cellHeight - self.styleConfig.separatorHeight, self.rightFixedWidth, self.styleConfig.separatorHeight)];
            rowLine.backgroundColor = self.styleConfig.separatorColor;
            [self.rightContainer addSubview:rowLine];
        }
    }
    
    // 修正contentSize
    CGFloat minContentHeight = MAX(self.totalContentHeight, self.contentScrollView.bounds.size.height);
    self.contentScrollView.contentSize = CGSizeMake(self.fixedVisibleWidth, minContentHeight);
}

- (void)addHeaderButtonToView:(UIView *)container columnIndex:(NSInteger)columnIndex config:(CustomTableColumnConfig *)config xOffset:(CGFloat)colX {
    if (!config.showHeaderButton || config.headerButtonType == CustomTableHeaderButtonTypeNone) return;
    
    UILabel *titleLabel = [container viewWithTag:columnIndex + 2000];
    if (!titleLabel) return;
    
    CGFloat buttonWidth = config.headerButtonWidth > 0 ? config.headerButtonWidth : 20;
    CGFloat buttonX = 0;
    
    if (config.headerButtonSpacingType == CustomTableHeaderButtonSpacingTypeText) {
        CGSize textSize = [titleLabel.text sizeWithAttributes:@{NSFontAttributeName: titleLabel.font}];
        CGFloat textEndX = colX + (config.width - textSize.width)/2 + textSize.width;
        buttonX = textEndX + self.styleConfig.headerButtonMargin;
    } else {
        buttonX = colX + config.width - buttonWidth - self.styleConfig.headerButtonMargin;
    }
    
    buttonX = MAX(colX + 2, MIN(buttonX, colX + config.width - buttonWidth - 2));
    
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = CGRectMake(buttonX, (self.headerHeight - buttonWidth)/2, buttonWidth, buttonWidth);
    button.tintColor = self.styleConfig.headerButtonTintColor;
    button.tag = columnIndex;
    [button addTarget:self action:@selector(onHeaderButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    
    switch (config.headerButtonType) {
        case CustomTableHeaderButtonTypeQuestion:
            [button setImage:[UIImage systemImageNamed:@"questionmark.circle"] forState:UIControlStateNormal];
            break;
        case CustomTableHeaderButtonTypeSort:
            if (config.sortDirection == CustomTableSortDirectionAsc) {
                [button setImage:[UIImage systemImageNamed:@"arrow.up.circle"] forState:UIControlStateNormal];
            } else if (config.sortDirection == CustomTableSortDirectionDesc) {
                [button setImage:[UIImage systemImageNamed:@"arrow.down.circle"] forState:UIControlStateNormal];
            } else {
                [button setImage:[UIImage systemImageNamed:@"arrow.up.arrow.down.circle"] forState:UIControlStateNormal];
            }
            break;
        case CustomTableHeaderButtonTypeCustom:
            [button setImage:config.customHeaderButtonImage forState:UIControlStateNormal];
            break;
        default: break;
    }
    
    [container addSubview:button];
    self.headerButtonCache[@(columnIndex)] = button;
}

- (void)onHeaderButtonTapped:(UIButton *)button {
    NSInteger columnIndex = button.tag;
    CustomTableColumnConfig *config = self.columnConfigs[columnIndex];
    
    if (config.headerButtonType == CustomTableHeaderButtonTypeSort) {
        switch (config.sortDirection) {
            case CustomTableSortDirectionNone: config.sortDirection = CustomTableSortDirectionAsc; break;
            case CustomTableSortDirectionAsc: config.sortDirection = CustomTableSortDirectionDesc; break;
            case CustomTableSortDirectionDesc: config.sortDirection = CustomTableSortDirectionNone; break;
        }
        [self updateHeaderButtonStateAtColumn:columnIndex];
    }
    
    if ([self.delegate respondsToSelector:@selector(customFixedTableView:didTapHeaderButtonAtColumn:buttonType:sortDirection:)]) {
        [self.delegate customFixedTableView:self didTapHeaderButtonAtColumn:columnIndex buttonType:config.headerButtonType sortDirection:config.sortDirection];
    }
}

- (void)updateHeaderButtonStateAtColumn:(NSInteger)columnIndex {
    UIButton *button = self.headerButtonCache[@(columnIndex)];
    if (!button) return;
    
    CustomTableColumnConfig *config = self.columnConfigs[columnIndex];
    if (config.headerButtonType == CustomTableHeaderButtonTypeSort) {
        if (config.sortDirection == CustomTableSortDirectionAsc) {
            [button setImage:[UIImage systemImageNamed:@"arrow.up.circle"] forState:UIControlStateNormal];
        } else if (config.sortDirection == CustomTableSortDirectionDesc) {
            [button setImage:[UIImage systemImageNamed:@"arrow.down.circle"] forState:UIControlStateNormal];
        } else {
            [button setImage:[UIImage systemImageNamed:@"arrow.up.arrow.down.circle"] forState:UIControlStateNormal];
        }
    }
}

- (void)onCellTapped:(UITapGestureRecognizer *)tap {
    NSInteger rowIndex = tap.view.tag;
    self.selectedRowIndex = rowIndex;
    [self buildContent];
    
    if ([self.delegate respondsToSelector:@selector(customFixedTableView:didSelectRowAtIndex:)]) {
        [self.delegate customFixedTableView:self didSelectRowAtIndex:rowIndex];
    }
}

#pragma mark - UIScrollViewDelegate
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    // 同步表头滚动
    if (scrollView == self.middleHorizontalScroll) {
        self.middleHeaderScroll.contentOffset = scrollView.contentOffset;
    } else if (scrollView == self.middleHeaderScroll) {
        self.middleHorizontalScroll.contentOffset = scrollView.contentOffset;
    }
}

#pragma mark - 公开方法
- (void)reloadData {
    [self calculateColumnWidths];
    [self buildHeader];
    [self buildContent];
    [self layoutIfNeeded];
}

- (void)selectRowAtIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= self.dataSource.count) {
        self.selectedRowIndex = -1;
    } else {
        self.selectedRowIndex = index;
    }
    [self buildContent];
}

#pragma mark - KVO & Dealloc
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (object == self.middleHorizontalScroll && [keyPath isEqualToString:@"contentOffset"]) {
        self.middleHeaderScroll.contentOffset = [change[NSKeyValueChangeNewKey] CGPointValue];
    }
}

- (void)dealloc {
    [self.middleHorizontalScroll removeObserver:self forKeyPath:@"contentOffset"];
}

@end
@implementation CustomTableStyleConfig



@end
@implementation CustomTableColumnConfig



@end
