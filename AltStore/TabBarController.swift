//
//  TabBarController.swift
//  DLS Loader
//

@preconcurrency import UIKit

extension TabBarController
{
    private enum Tab: Int, CaseIterable
    {
        case myApps
        case settings
    }
}

final class TabBarController: UITabBarController
{
    private var initialSegue: (identifier: String, sender: Any?)?
    
    private var _viewDidAppear = false
    
    private var sourcesViewController: SourcesViewController?
    
    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.importApp(_:)), name: AppDelegate.importAppDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.presentSources(_:)), name: AppDelegate.addSourceDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }
    
    override func viewDidLoad() 
    {
        super.viewDidLoad()
        debugLog("[TabBarController] viewDidLoad()")
        
        // Keep only My Apps (storyboard index 3) and Settings (storyboard index 4) visible;
        // underlying News, Sources, and Browse code remains untouched.
        if let controllers = self.viewControllers, controllers.count >= 5
        {
            self.viewControllers = [controllers[3], controllers[4]]
            self.selectedIndex = Tab.myApps.rawValue
        }
        
        BrandBackground.chooseForLaunch()
        BrandTheme.apply(to: self)
        for case let nav as UINavigationController in self.viewControllers ?? [] where nav.delegate == nil
        {
            nav.delegate = self
        }
    }
    
    override func viewDidAppear(_ animated: Bool)
    {
        super.viewDidAppear(animated)
        debugLog("[TabBarController] viewDidAppear() — TabBarController is now visible")
        
        _viewDidAppear = true
        self.view.window?.overrideUserInterfaceStyle = .dark
        self.applyBrandBackgrounds()
        self.addCreditFooterIfNeeded()
        
        if let (identifier, sender) = self.initialSegue
        {
            self.initialSegue = nil
            self.performSegue(withIdentifier: identifier, sender: sender)
        }
    }
    
    override func performSegue(withIdentifier identifier: String, sender: Any?)
    {
        guard _viewDidAppear else {
            self.initialSegue = (identifier, sender)
            return
        }
        
        super.performSegue(withIdentifier: identifier, sender: sender)
    }
}

extension TabBarController
{
    @objc func presentSources(_ sender: Any)
    {
        // Sources tab is intentionally hidden in DLS Loader.
    }
}

private extension TabBarController
{
    @objc func importApp(_ notification: Notification)
    {
        self.selectedIndex = Tab.myApps.rawValue
    }

    @objc func openErrorLog(_ notification: Notification)
    {
        self.selectedIndex = Tab.settings.rawValue
    }
}


// MARK: - Branding backgrounds

enum BrandBackground
{
    static let imageNames = (1...9).map { "BrandBackground\($0)" }
    private(set) static var current: String = "BrandBackground1"
    
    static func chooseForLaunch()
    {
        current = imageNames.randomElement() ?? current
    }
    
    static func makeView() -> UIView
    {
        let container = UIView()
        container.tag = 0x4252414E
        let imageView = UIImageView(image: UIImage(named: current))
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.frame = container.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.addSubview(imageView)
        
        // Soft scrim keeps text readable on top of busy artwork.
        let scrim = UIView(frame: container.bounds)
        scrim.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrim.backgroundColor = UIColor(red: 8/255, green: 9/255, blue: 13/255, alpha: 0.6)
        container.addSubview(scrim)
        return container
    }
    
    static func apply(to viewController: UIViewController)
    {
        guard viewController.isViewLoaded else { return }
        let root = viewController.view!
        
        if let collectionView = root as? UICollectionView ?? (viewController as? UICollectionViewController)?.collectionView
        {
            if collectionView.backgroundView?.tag != 0x4252414E { collectionView.backgroundView = makeView() }
            collectionView.backgroundColor = .clear
        }
        else if let tableView = root as? UITableView ?? (viewController as? UITableViewController)?.tableView
        {
            if tableView.backgroundView?.tag != 0x4252414E { tableView.backgroundView = makeView() }
            tableView.backgroundColor = .clear
        }
        else
        {
            // Do not insert a full-screen subview into generic controllers.
            // UIHostingController may add its SwiftUI host view later in its own
            // hierarchy, which can leave this background above and obscure it.
            // A background color keeps pushed Settings content visible.
            root.backgroundColor = .settingsBackground
        }
    }
}

extension TabBarController: UINavigationControllerDelegate
{
    func addCreditFooterIfNeeded()
    {
        guard !self.view.subviews.contains(where: { $0.tag == 0x444C5343 }) else { return }
        let footer = DlsCredits.makeFooter()
        footer.tag = 0x444C5343
        self.view.addSubview(footer)
        NSLayoutConstraint.activate([
            footer.leadingAnchor.constraint(equalTo: self.view.leadingAnchor, constant: 16),
            footer.trailingAnchor.constraint(equalTo: self.view.trailingAnchor, constant: -16),
            footer.bottomAnchor.constraint(equalTo: self.tabBar.topAnchor, constant: -4)
        ])
    }
    

    func applyBrandBackgrounds()
    {
        for case let nav as UINavigationController in self.viewControllers ?? []
        {
            nav.viewControllers.forEach { BrandBackground.apply(to: $0) }
        }
    }
    
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool)
    {
        BrandBackground.apply(to: viewController)
    }
}


// MARK: - DLS Loader credits

enum DlsCredits
{
    static let creator = Brand.creator
    static let githubDisplay = Brand.githubDisplay
    static let githubURL = Brand.githubURL
    
    static func labels(in view: UIView) -> [UILabel]
    {
        view.subviews.flatMap { ($0 as? UILabel).map { [$0] } ?? labels(in: $0) }
    }
    
    static func makeFooter() -> UILabel
    {
        let label = UILabel()
        label.text = "Made by \(creator) - \(githubDisplay)"
        label.numberOfLines = 2
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(UITapGestureRecognizer(target: FooterTapHandler.shared, action: #selector(FooterTapHandler.openGitHub)))
        label.font = UIFontMetrics(forTextStyle: .caption2).scaledFont(for: .systemFont(ofSize: 11, weight: .semibold))
        label.adjustsFontForContentSizeCategory = true
        label.textColor = UIColor.white.withAlphaComponent(0.6)
        label.shadowColor = UIColor.black.withAlphaComponent(0.6)
        label.shadowOffset = CGSize(width: 0, height: 1)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }
}


final class FooterTapHandler: NSObject
{
    static let shared = FooterTapHandler()
    @objc func openGitHub() { UIApplication.shared.open(DlsCredits.githubURL) }
}


// MARK: - Theme matching the background artwork

enum BrandTheme
{
    // Palette from the DLS Loader design.
    static let accentColor = UIColor(red: 20/255, green: 126/255, blue: 251/255, alpha: 1)      // #147EFB
    static let selectedTabColor = UIColor(red: 66/255, green: 165/255, blue: 255/255, alpha: 1) // #42A5FF
    static let cardColor = UIColor(red: 21/255, green: 24/255, blue: 32/255, alpha: 0.74)       // #151820
    static let cardBorderColor = UIColor.white.withAlphaComponent(0.15)
    static let secondaryTextColor = UIColor(red: 193/255, green: 194/255, blue: 203/255, alpha: 1) // #C1C2CB
    
    static func apply(to tabBarController: UITabBarController)
    {
        tabBarController.view.tintColor = accentColor
        tabBarController.tabBar.tintColor = selectedTabColor
        
        // Settings and other lists: glass rows on top of the artwork.
        let cell = UITableViewCell.appearance(whenContainedInInstancesOf: [SettingsViewController.self])
        cell.backgroundColor = cardColor.withAlphaComponent(0.88)
        UITableView.appearance(whenContainedInInstancesOf: [SettingsViewController.self]).separatorColor = UIColor.white.withAlphaComponent(0.09)
        UISwitch.appearance().onTintColor = UIColor(red: 22/255, green: 133/255, blue: 248/255, alpha: 1) // #1685F8
        UILabel.appearance(whenContainedInInstancesOf: [UITableViewHeaderFooterView.self]).textColor = UIColor.white.withAlphaComponent(0.65)

        // Artwork is busy and mostly dark, so the whole UI runs in dark mode with glass bars.
        tabBarController.overrideUserInterfaceStyle = .dark
        
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        tabAppearance.backgroundColor = UIColor.black.withAlphaComponent(0.2)
        tabBarController.tabBar.standardAppearance = tabAppearance
        tabBarController.tabBar.scrollEdgeAppearance = tabAppearance
        tabBarController.tabBar.unselectedItemTintColor = UIColor.white.withAlphaComponent(0.6)
        
        for case let nav as UINavigationController in tabBarController.viewControllers ?? []
        {
            let navAppearance = UINavigationBarAppearance()
            navAppearance.configureWithTransparentBackground()
            navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
            navAppearance.largeTitleTextAttributes = [
                .foregroundColor: UIColor.white,
                .font: UIFont.systemFont(ofSize: 34, weight: .heavy),
                .kern: -1
            ]
            let scrolled = UINavigationBarAppearance()
            scrolled.configureWithTransparentBackground()
            scrolled.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
            scrolled.titleTextAttributes = [.foregroundColor: UIColor.white]
            nav.navigationBar.standardAppearance = scrolled
            nav.navigationBar.compactAppearance = scrolled
            nav.navigationBar.scrollEdgeAppearance = navAppearance
        }
    }
}
