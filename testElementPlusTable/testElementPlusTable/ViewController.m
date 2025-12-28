#import "ViewController.h"
#import "MJRefresh/MJRefresh.h"
#import "CustomFixedTableView.h"

@interface ViewController () <CustomFixedTableViewDelegate>
@property (nonatomic, strong) CustomFixedTableView *tableView;
@property (nonatomic, assign) NSInteger currentPage;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, strong) NSMutableArray *dataScource;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.dataScource = [NSMutableArray array];
    self.currentPage = 1;
    self.isLoading = NO;
    
    [self setupOriginalTableView];
    [self setupMJRefresh];
    [self.tableView.contentScrollView.mj_header beginRefreshing];
}

- (void)setupOriginalTableView {
    CGFloat topHeight = self.view.safeAreaInsets.top + 44;
    CGRect tableFrame = CGRectMake(0, topHeight, self.view.bounds.size.width, self.view.bounds.size.height - topHeight - 200);
    self.tableView = [[CustomFixedTableView alloc] initWithFrame:tableFrame];
    self.tableView.delegate = self;
    self.tableView.columnConfigs = [self createCustomColumnConfigs];
    [self.view addSubview:self.tableView];
}

- (NSArray<CustomTableColumnConfig *> *)createCustomColumnConfigs {
    NSMutableArray *configs = [NSMutableArray array];
    __weak typeof(self) weakSelf = self;

    // 列1：序号（左固定 + 复杂组合Cell）
    CustomTableColumnConfig *indexConfig = [CustomTableColumnConfig new];
    indexConfig.title = @"序号";
    indexConfig.width = 100;
    indexConfig.isLeftFixed = YES;
    indexConfig.showHeaderButton = YES;
    indexConfig.headerButtonType = CustomTableHeaderButtonTypeCustom;
    indexConfig.customHeaderButtonImage = [UIImage systemImageNamed:@"number.circle.fill"];
    
    indexConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 序号圆形图标
        UIView *numBg = [[UIView alloc] initWithFrame:CGRectMake(8, (44-28)/2, 28, 28)];
        numBg.layer.cornerRadius = 14;
        numBg.backgroundColor = [UIColor systemBlueColor];
        [cellView addSubview:numBg];
        
        UILabel *numLabel = [[UILabel alloc] initWithFrame:numBg.bounds];
        numLabel.text = rowData[0];
        numLabel.textColor = [UIColor whiteColor];
        numLabel.font = [UIFont boldSystemFontOfSize:14];
        numLabel.textAlignment = NSTextAlignmentCenter;
        [numBg addSubview:numLabel];

        // 状态标签
        UILabel *statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMaxX(numBg.frame)+8, (44-20)/2, 30, 20)];
        statusLabel.layer.cornerRadius = 10;
        statusLabel.clipsToBounds = YES;
        if (rowIndex % 2 == 0) {
            statusLabel.text = @"正常";
            statusLabel.backgroundColor = [UIColor systemGreenColor];
        } else {
            statusLabel.text = @"异常";
            statusLabel.backgroundColor = [UIColor systemRedColor];
        }
        statusLabel.textColor = [UIColor whiteColor];
        statusLabel.font = [UIFont systemFontOfSize:10];
        statusLabel.textAlignment = NSTextAlignmentCenter;
        [cellView addSubview:statusLabel];

        // 操作按钮
        UIButton *operBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        operBtn.frame = CGRectMake(CGRectGetMaxX(statusLabel.frame)+5, (44-22)/2, 22, 22);
        [operBtn setImage:[UIImage systemImageNamed:@"ellipsis.circle"] forState:UIControlStateNormal];
        [operBtn setTintColor:[UIColor darkGrayColor]];
        [operBtn addTarget:weakSelf action:@selector(indexCellOperBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        operBtn.tag = rowIndex;
        [cellView addSubview:operBtn];

        return cellView;
    };
    [configs addObject:indexConfig];

    // 列2：姓名（富文本 + 头像 + 验证图标）
    CustomTableColumnConfig *nameConfig = [CustomTableColumnConfig new];
    nameConfig.title = @"姓名";
    nameConfig.width = 150;
    nameConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 用户头像
        UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(8, (44-30)/2, 30, 30)];
        avatar.layer.cornerRadius = 15;
        avatar.clipsToBounds = YES;
        if (rowIndex % 3 == 0) {
            avatar.image = [UIImage systemImageNamed:@"person.circle.fill"];
            avatar.tintColor = [UIColor systemBlueColor];
        } else if (rowIndex % 3 == 1) {
            avatar.image = [UIImage systemImageNamed:@"person.fill"];
            avatar.tintColor = [UIColor systemPinkColor];
        } else {
            avatar.image = [UIImage systemImageNamed:@"person.crop.circle.fill"];
            avatar.tintColor = [UIColor systemOrangeColor];
        }
        [cellView addSubview:avatar];

        // 富文本姓名
        UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMaxX(avatar.frame)+8, 5, config.width-60, 18)];
        NSString *name = rowData[1];
        NSMutableAttributedString *attStr = [[NSMutableAttributedString alloc] initWithString:name];
        [attStr addAttribute:NSFontAttributeName value:[UIFont boldSystemFontOfSize:15] range:NSMakeRange(0, name.length)];
        [attStr addAttribute:NSForegroundColorAttributeName value:[UIColor darkGrayColor] range:NSMakeRange(0, 2)];
        nameLabel.attributedText = attStr;
        [cellView addSubview:nameLabel];

        // 等级标签
        UILabel *levelLabel = [[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMaxX(avatar.frame)+8, CGRectGetMaxY(nameLabel.frame)+2, 60, 12)];
        levelLabel.text = [NSString stringWithFormat:@"VIP%ld", rowIndex%5+1];
        levelLabel.font = [UIFont systemFontOfSize:10];
        levelLabel.textColor = [UIColor systemPurpleColor];
        [cellView addSubview:levelLabel];

        // 验证图标
        UIImageView *verifyIcon = [[UIImageView alloc] initWithFrame:CGRectMake(config.width-24, (44-24)/2, 24, 24)];
        verifyIcon.image = [UIImage systemImageNamed:@"checkmark.shield.fill"];
        verifyIcon.tintColor = [UIColor systemGreenColor];
        [cellView addSubview:verifyIcon];

        return cellView;
    };
    [configs addObject:nameConfig];

    // 列3：年龄（进度条 + 数字 + 趋势图标）
    CustomTableColumnConfig *ageConfig = [CustomTableColumnConfig new];
    ageConfig.title = @"年龄";
    ageConfig.width = 120;
    ageConfig.showHeaderButton = YES;
    ageConfig.headerButtonType = CustomTableHeaderButtonTypeSort;
    ageConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 年龄数字
        NSInteger age = [rowData[2] integerValue];
        UILabel *ageLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 5, 40, 18)];
        ageLabel.text = [NSString stringWithFormat:@"%ld", age];
        ageLabel.font = [UIFont boldSystemFontOfSize:18];
        ageLabel.textColor = [UIColor systemOrangeColor];
        [cellView addSubview:ageLabel];

        // 年龄进度条
        UIView *progressBg = [[UIView alloc] initWithFrame:CGRectMake(8, CGRectGetMaxY(ageLabel.frame)+2, config.width-16, 6)];
        progressBg.layer.cornerRadius = 3;
        progressBg.backgroundColor = [UIColor lightGrayColor];
        [cellView addSubview:progressBg];

        UIView *progress = [[UIView alloc] initWithFrame:CGRectMake(0, 0, (age/100.0)*progressBg.bounds.size.width, 6)];
        progress.layer.cornerRadius = 3;
        progress.backgroundColor = [UIColor systemOrangeColor];
        [progressBg addSubview:progress];

        // 趋势图标
        UIImageView *trendIcon = [[UIImageView alloc] initWithFrame:CGRectMake(config.width-24, (44-24)/2, 24, 24)];
        if (age > 25) {
            trendIcon.image = [UIImage systemImageNamed:@"arrow.up.circle.fill"];
            trendIcon.tintColor = [UIColor systemRedColor];
        } else {
            trendIcon.image = [UIImage systemImageNamed:@"arrow.down.circle.fill"];
            trendIcon.tintColor = [UIColor systemGreenColor];
        }
        [cellView addSubview:trendIcon];

        return cellView;
    };
    [configs addObject:ageConfig];

    // 列4：性别（开关按钮 + 图标 + 文字）
    CustomTableColumnConfig *genderConfig = [CustomTableColumnConfig new];
    genderConfig.title = @"性别";
    genderConfig.width = 500;
    genderConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 性别图标
        UIImageView *genderIcon = [[UIImageView alloc] initWithFrame:CGRectMake(8, (44-28)/2, 28, 28)];
        NSString *gender = rowData[3];
        if ([gender isEqualToString:@"男"]) {
            genderIcon.image = [UIImage systemImageNamed:@"person.circle.fill"];
            genderIcon.tintColor = [UIColor systemBlueColor];
        } else {
            genderIcon.image = [UIImage systemImageNamed:@"person.crop.circle.fill"];
            genderIcon.tintColor = [UIColor systemPinkColor];
        }
        [cellView addSubview:genderIcon];

        // 性别文字
        UILabel *genderLabel = [[UILabel alloc] initWithFrame:CGRectMake(CGRectGetMaxX(genderIcon.frame)+8, (44-18)/2, 20, 18)];
        genderLabel.text = gender;
        genderLabel.font = [UIFont boldSystemFontOfSize:15];
        genderLabel.textColor = [UIColor darkGrayColor];
        [cellView addSubview:genderLabel];

        // 开关按钮
        UISwitch *genderSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(config.width-50, (44-31)/2, 51, 31)];
        genderSwitch.on = [gender isEqualToString:@"男"];
        [genderSwitch addTarget:weakSelf action:@selector(genderSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        genderSwitch.tag = rowIndex;
        [cellView addSubview:genderSwitch];

        return cellView;
    };
    [configs addObject:genderConfig];

    // 列5：地址（折叠/展开 + 箭头 + 多行文字）
    CustomTableColumnConfig *addrConfig = [CustomTableColumnConfig new];
    addrConfig.title = @"地址";
    addrConfig.width = 500;
    addrConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;
        cellView.userInteractionEnabled = YES;

        // 地址文字
        UILabel *addrLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 0, config.width-30, 44)];
        addrLabel.tag = 1000 + rowIndex;
        NSString *addr = rowData[4];
        if (addr.length > 10) {
            addrLabel.text = [NSString stringWithFormat:@"%@...", [addr substringToIndex:10]];
        } else {
            addrLabel.text = addr;
        }
        addrLabel.font = [UIFont systemFontOfSize:12];
        addrLabel.textColor = [UIColor darkGrayColor];
        addrLabel.numberOfLines = 2;
        [cellView addSubview:addrLabel];

        // 展开/折叠箭头
        UIImageView *arrowIcon = [[UIImageView alloc] initWithFrame:CGRectMake(config.width-24, (44-24)/2, 24, 24)];
        arrowIcon.tag = 2000 + rowIndex;
        arrowIcon.image = [UIImage systemImageNamed:@"chevron.right"];
        arrowIcon.tintColor = [UIColor lightGrayColor];
        [cellView addSubview:arrowIcon];

        // 点击手势
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:weakSelf action:@selector(addrCellTapped:)];
        tap.view.tag = rowIndex;
        [cellView addGestureRecognizer:tap];

        return cellView;
    };
    [configs addObject:addrConfig];

    // 列6：电话（复制按钮 + 隐藏文字 + 提示图标）
    CustomTableColumnConfig *phoneConfig = [CustomTableColumnConfig new];
    phoneConfig.title = @"电话";
    phoneConfig.width = 150;
    phoneConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 隐藏后的电话
        NSString *phone = rowData[5];
        if (phone.length >= 11) {
            phone = [NSString stringWithFormat:@"%@****%@", [phone substringToIndex:3], [phone substringFromIndex:7]];
        }
        UILabel *phoneLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, (44-18)/2, config.width-60, 18)];
        phoneLabel.text = phone;
        phoneLabel.font = [UIFont systemFontOfSize:13];
        phoneLabel.textColor = [UIColor systemGreenColor];
        [cellView addSubview:phoneLabel];

        // 复制按钮
        UIButton *copyBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        copyBtn.frame = CGRectMake(config.width-48, (44-28)/2, 28, 28);
        [copyBtn setImage:[UIImage systemImageNamed:@"doc.on.doc.fill"] forState:UIControlStateNormal];
        [copyBtn setImage:[UIImage systemImageNamed:@"doc.on.doc.fill"] forState:UIControlStateHighlighted];
//        [copyBtn setTintColor:[UIColor systemBlueColor] forState:UIControlStateNormal];
//        [copyBtn setTintColor:[UIColor systemGreenColor] forState:UIControlStateHighlighted];
        [copyBtn addTarget:weakSelf action:@selector(copyPhoneBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        copyBtn.tag = rowIndex;
        [cellView addSubview:copyBtn];

        // 复制提示图标
        UIImageView *copyTipIcon = [[UIImageView alloc] initWithFrame:CGRectMake(config.width-24, (44-24)/2, 24, 24)];
        copyTipIcon.tag = 3000 + rowIndex;
        copyTipIcon.image = [UIImage systemImageNamed:@"checkmark.circle.fill"];
        copyTipIcon.tintColor = [UIColor systemGreenColor];
        copyTipIcon.hidden = YES;
        [cellView addSubview:copyTipIcon];

        return cellView;
    };
    [configs addObject:phoneConfig];

    // 列7：备注（输入框 + 保存按钮 + 图标）
    CustomTableColumnConfig *descConfig = [CustomTableColumnConfig new];
    descConfig.title = @"备注";
    descConfig.width = 120;
    descConfig.isRightFixed = YES;
    descConfig.cellViewCreator = ^UIView *(CustomTableColumnConfig *config, NSArray *rowData, NSInteger rowIndex, BOOL isSelected) {
        UIView *cellView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, config.width, 44)];
        cellView.backgroundColor = isSelected ? [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:0.1] : [UIColor whiteColor];
        cellView.layer.borderWidth = 0.5;
        cellView.layer.borderColor = [UIColor lightGrayColor].CGColor;

        // 备注输入框
        UITextField *descTF = [[UITextField alloc] initWithFrame:CGRectMake(8, (44-28)/2, config.width-50, 28)];
        descTF.tag = 4000 + rowIndex;
        descTF.placeholder = @"编辑备注";
        descTF.text = rowData[6];
        descTF.font = [UIFont systemFontOfSize:12];
        descTF.borderStyle = UITextBorderStyleRoundedRect;
        descTF.clearButtonMode = UITextFieldViewModeWhileEditing;
        [cellView addSubview:descTF];

        // 保存按钮
        UIButton *saveBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        saveBtn.frame = CGRectMake(config.width-36, (44-24)/2, 28, 24);
        [saveBtn setImage:[UIImage systemImageNamed:@"square.and.arrow.down.fill"] forState:UIControlStateNormal];
        [saveBtn setTintColor:[UIColor systemBlueColor]];
        [saveBtn addTarget:weakSelf action:@selector(saveDescBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
        saveBtn.tag = rowIndex;
        [cellView addSubview:saveBtn];

        return cellView;
    };
    [configs addObject:descConfig];

    return configs;
}

#pragma mark - 自定义Cell交互事件
- (void)indexCellOperBtnTapped:(UIButton *)button {
    NSInteger rowIndex = button.tag;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"操作" message:[NSString stringWithFormat:@"第%ld行操作", rowIndex] preferredStyle:UIAlertControllerStyleActionSheet];
    
    // iPad 适配：指定ActionSheet弹出位置
    if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
        alert.popoverPresentationController.sourceView = button;
        alert.popoverPresentationController.sourceRect = button.bounds;
        alert.popoverPresentationController.permittedArrowDirections = UIPopoverArrowDirectionAny;
    }
    
    [alert addAction:[UIAlertAction actionWithTitle:@"编辑" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        NSLog(@"编辑第%ld行", rowIndex);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"删除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        [self.dataScource removeObjectAtIndex:rowIndex];
        self.tableView.dataSource = self.dataScource;
        [self.tableView reloadData];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

// 其他方法保持不变...

- (void)genderSwitchChanged:(UISwitch *)sender {
    NSInteger rowIndex = sender.tag;
    if (rowIndex >= self.dataScource.count) return;
    
    NSMutableArray *rowData = [self.dataScource[rowIndex] mutableCopy];
    rowData[3] = sender.on ? @"男" : @"女";
    self.dataScource[rowIndex] = rowData;
    [self.tableView reloadData];
}

- (void)addrCellTapped:(UITapGestureRecognizer *)tap {
    NSInteger rowIndex = tap.view.tag;
    UIView *cellView = tap.view;
    
    UILabel *addrLabel = [cellView viewWithTag:1000 + rowIndex];
    UIImageView *arrowIcon = [cellView viewWithTag:2000 + rowIndex];
    NSString *originalAddr = self.dataScource[rowIndex][4];
    
    if ([addrLabel.text hasSuffix:@"..."]) {
        addrLabel.text = originalAddr;
        arrowIcon.image = [UIImage systemImageNamed:@"chevron.down"];
    } else {
        if (originalAddr.length > 10) {
            addrLabel.text = [NSString stringWithFormat:@"%@...", [originalAddr substringToIndex:10]];
        }
        arrowIcon.image = [UIImage systemImageNamed:@"chevron.right"];
    }
}

- (void)copyPhoneBtnTapped:(UIButton *)button {
    NSInteger rowIndex = button.tag;
    if (rowIndex >= self.dataScource.count) return;
    
    NSString *phone = self.dataScource[rowIndex][5];
    [UIPasteboard generalPasteboard].string = phone;
    
    UIView *cellView = button.superview;
    UIImageView *copyTipIcon = [cellView viewWithTag:3000 + rowIndex];
    copyTipIcon.hidden = NO;
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        copyTipIcon.hidden = YES;
    });
}

- (void)saveDescBtnTapped:(UIButton *)button {
    NSInteger rowIndex = button.tag;
    if (rowIndex >= self.dataScource.count) return;
    
    UIView *cellView = button.superview;
    UITextField *descTF = [cellView viewWithTag:4000 + rowIndex];
    NSString *newDesc = descTF.text ?: @"";
    
    NSMutableArray *rowData = [self.dataScource[rowIndex] mutableCopy];
    rowData[6] = newDesc;
    self.dataScource[rowIndex] = rowData;
    
    UIView *toast = [[UIView alloc] initWithFrame:CGRectMake((self.view.bounds.size.width-150)/2, self.view.bounds.size.height-100, 150, 30)];
    toast.backgroundColor = [UIColor blackColor];
    toast.layer.cornerRadius = 15;
    UILabel *toastLabel = [[UILabel alloc] initWithFrame:toast.bounds];
    toastLabel.text = @"备注保存成功";
    toastLabel.textColor = [UIColor whiteColor];
    toastLabel.font = [UIFont systemFontOfSize:12];
    toastLabel.textAlignment = NSTextAlignmentCenter;
    [toast addSubview:toastLabel];
    [self.view addSubview:toast];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [toast removeFromSuperview];
    });
}

#pragma mark - MJRefresh配置
- (void)setupMJRefresh {
    // 下拉刷新
    self.tableView.contentScrollView.mj_header = [MJRefreshNormalHeader headerWithRefreshingBlock:^{
        if (self.isLoading) {
            [self.tableView.contentScrollView.mj_header endRefreshing];
            return;
        }
        self.isLoading = YES;
        self.currentPage = 1;
        
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.dataScource removeAllObjects];
            self.dataScource = [self createTestDataWithPage:self.currentPage].mutableCopy;
            self.tableView.dataSource = self.dataScource;
            [self.tableView reloadData];
            
            [self.tableView.contentScrollView.mj_header endRefreshing];
            [self.tableView.contentScrollView.mj_footer resetNoMoreData];
            self.isLoading = NO;
        });
    }];
    
    // 上拉加载
    self.tableView.contentScrollView.mj_footer = [MJRefreshBackNormalFooter footerWithRefreshingBlock:^{
        if (self.isLoading || self.currentPage >= 3) {
            [self.tableView.contentScrollView.mj_footer endRefreshingWithNoMoreData];
            return;
        }
        self.isLoading = YES;
        self.currentPage++;
        
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self.dataScource addObjectsFromArray:[self createTestDataWithPage:self.currentPage]];
            self.tableView.dataSource = self.dataScource;
            [self.tableView reloadData];
            
            if (self.currentPage >= 3) {
                [self.tableView.contentScrollView.mj_footer endRefreshingWithNoMoreData];
            } else {
                [self.tableView.contentScrollView.mj_footer endRefreshing];
            }
            self.isLoading = NO;
        });
    }];
}

#pragma mark - 测试数据生成
- (NSArray *)createTestDataWithPage:(NSInteger)page {
    NSMutableArray *data = [NSMutableArray array];
    NSInteger startIndex = (page - 1) * 10 + 1;
    
    for (NSInteger i = startIndex; i < startIndex + 10; i++) {
        NSArray *row = @[
            [NSString stringWithFormat:@"%ld", i],
            [NSString stringWithFormat:@"用户%ld", i],
            [NSString stringWithFormat:@"%ld", 20 + (i % 10)],
            (i % 2 == 0) ? @"男" : @"女",
            [NSString stringWithFormat:@"北京市朝阳区建国路88号院%ld号楼%ld单元%ld室", i, i%10+1, i%20+1],
            [NSString stringWithFormat:@"138%08ld", i],
            [NSString stringWithFormat:@"备注%ld", i]
        ];
        [data addObject:row];
    }
    return data;
}

#pragma mark - CustomFixedTableViewDelegate
- (void)customFixedTableView:(UIView *)tableView didSelectRowAtIndex:(NSInteger)rowIndex {
    NSLog(@"选中第%ld行", rowIndex);
}

- (void)customFixedTableView:(UIView *)tableView didTapHeaderButtonAtColumn:(NSInteger)columnIndex buttonType:(CustomTableHeaderButtonType)buttonType sortDirection:(CustomTableSortDirection)sortDirection {
    NSLog(@"点击第%ld列按钮，类型：%ld，排序：%ld", columnIndex, buttonType, sortDirection);
    self.tableView.columnConfigs[columnIndex].sortDirection = sortDirection;
    [self.tableView reloadData];
}

@end
