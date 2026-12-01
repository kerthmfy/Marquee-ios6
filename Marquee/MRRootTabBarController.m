#import "MRRootTabBarController.h"

#import "MRAppEnvironment.h"
#import "MRAppearance.h"
#import "MRForYouViewController.h"
#import "MRLibraryViewController.h"
#import "MRSearchViewController.h"
#import "MRProfileViewController.h"

@interface MRRootTabBarController ()
@property (nonatomic, strong) MRAppEnvironment *environment;
@property (nonatomic, assign) CGFloat styledTabBarWidth;
- (void)restyleTabBarIfNeeded;
@end

@implementation MRRootTabBarController

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
    // UITabBar can finish creating its item views after -init. Reapply the
    // chrome once the bar is on screen so the iOS 6 selection panel and icons
    // are present on the first launch.
    [self restyleTabBarIfNeeded];
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    [self restyleTabBarIfNeeded];
}

- (void)restyleTabBarIfNeeded
{
    CGFloat width = CGRectGetWidth(self.tabBar.bounds);
    if (width <= 0.0 || width == self.styledTabBarWidth) {
        return;
    }

    [MRAppearance styleTabBar:self.tabBar];
    self.styledTabBarWidth = width;
}

- (id)init
{
    return [self initWithEnvironment:nil];
}

- (instancetype)initWithEnvironment:(MRAppEnvironment *)environment
{
    self = [super init];
    if (self) {
        _environment = environment;
        MRForYouViewController *forYou =
            [[MRForYouViewController alloc] initWithEnvironment:environment];
        MRLibraryViewController *library =
            [[MRLibraryViewController alloc] initWithEnvironment:environment];
        MRSearchViewController *search =
            [[MRSearchViewController alloc] initWithAPIClient:environment.apiClient
                                                   preferences:environment.preferences
                                                    imageCache:environment.imageCache];
        search.environment = environment;
        MRProfileViewController *profile =
            [[MRProfileViewController alloc] initWithEnvironment:environment];

        NSArray *viewControllers = [NSArray arrayWithObjects:
                                    [self navigationControllerWithRoot:forYou title:@"For You"],
                                    [self navigationControllerWithRoot:library title:@"Library"],
                                    [self navigationControllerWithRoot:search title:@"Search"],
                                    [self navigationControllerWithRoot:profile title:@"Profile"],
                                    nil];
        self.viewControllers = viewControllers;
        self.selectedIndex = 0;

        // Any sliver the tab bar does not cover should read as canvas, not as a
        // lighter strip above the bar.
        self.view.backgroundColor = [MRAppearance groupBackground];

        [MRAppearance styleTabBar:self.tabBar];
    }
    return self;
}

- (UINavigationController *)navigationControllerWithRoot:(UIViewController *)rootViewController title:(NSString *)title
{
    UINavigationController *navigationController =
        [[UINavigationController alloc] initWithRootViewController:rootViewController];
    [MRAppearance styleNavigationBar:navigationController.navigationBar];
    navigationController.tabBarItem =
        [[UITabBarItem alloc] initWithTitle:title image:nil tag:0];
    return navigationController;
}

@end
