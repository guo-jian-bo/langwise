import Cocoa
import FlutterMacOS
import UserNotifications
import AppKit
import AVFoundation

public class PermissionsMacosPlugin: NSObject, FlutterPlugin {

    // 文件读写权限-持久化书签
    private var bookmarks = [String: Data]()
    private var activeURLs = [URL]()

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "permissions_macos_plugin", binaryMessenger: registrar.messenger)
        let instance = PermissionsMacosPlugin()
        // 加载持久化的书签
        instance.loadBookmarks()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "openSettings":
            self.openSettings()
        case "openSpecificSettings":
            handleOpenSpecificSettings(call, result)
        case "requestNotificationPermission":
            self.requestNotificationPermission(result: result)
        case "requestCameraPermission":
            self.requestCameraPermission(result: result)
        case "requestMicrophonePermission":
            self.requestMicrophonePermission(result: result)
            // 请求目录读写权限
        case "requestDirectoryAccess":
            requestDirectoryAccess(call, result)
            // 检查目录权限
        case "checkDirectoryAccess":
            handleCheckAccess(call, result)
            // 请求文件读写权限
        case "requestFileAccess":
            handleFileRequestAccess(call, result)
            // 检查文件读写权限
        case "checkFileAccess":
            handleFileCheckAccess(call, result)
            // 启动安全作用域
        case "startAccessing":
            handleStartAccessing(call, result)
            // 停止安全作用域
        case "stopAccessing":
            handleStopAccessing(call, result)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

 private func openSettings() {
         DispatchQueue.main.async {
               // 使用NSWorkspace打开隐私与安全性设置
               if #available(macOS 13, *) {
                   // macOS 13 (Ventura) 及以上版本
                   if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                       NSWorkspace.shared.open(url)
                   }
               } else {
                   // macOS 12及以下版本
                   if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                       NSWorkspace.shared.open(url)
                   } else {
                       // 备选方案：直接打开系统偏好设置应用
                       let prefPath = "/System/Applications/System Preferences.app"
                       if FileManager.default.fileExists(atPath: prefPath) {
                           NSWorkspace.shared.open(URL(fileURLWithPath: prefPath))
                       } else {
                           // 旧版macOS的系统偏好设置路径
                           let legacyPrefPath = "/Applications/System Preferences.app"
                           if FileManager.default.fileExists(atPath: legacyPrefPath) {
                               NSWorkspace.shared.open(URL(fileURLWithPath: legacyPrefPath))
                           }
                       }
                   }
               }
           }
    }
    
    /// 处理打开特定权限设置页面的请求
    /// - Parameters:
    ///   - call: Flutter方法调用对象
    ///   - result: Flutter回调结果
    private func handleOpenSpecificSettings(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        if let args = call.arguments as? [String: Any],
           let permission = args["permission"] as? String {
            self.openSpecificSettings(permission: permission, result: result)
        } else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "参数错误", details: nil))
        }
    }
    
    /// 打开特定权限的系统设置页面
    /// - Parameters:
    ///   - permission: 权限类型("camera", "microphone", "notification", "photos", 等)
    ///   - result: Flutter回调结果
    private func openSpecificSettings(permission: String, result: @escaping FlutterResult) {
        DispatchQueue.main.async {
            var urlString: String = ""
            
            // 根据权限类型确定URL
            switch permission {
            case "camera":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"
            case "microphone":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"
            case "notification":
                if #available(macOS 13, *) {
                    urlString = "x-apple.systempreferences:com.apple.preference.notifications"
                } else {
                    urlString = "x-apple.systempreferences:com.apple.preference.notifications"
                }
            case "photos":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos"
            case "location":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices"
            case "contacts":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Contacts"
            case "calendar":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
            case "reminders":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders"
            case "files":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
            case "accessibility":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
            case "screenRecording":
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
            default:
                // 默认打开隐私设置主页
                urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy"
            }
            
            // 尝试使用URL Scheme打开特定隐私设置
            if let url = URL(string: urlString) {
                NSWorkspace.shared.open(url)
                result(true)
            } else {
                // 备选方案：使用AppleScript打开特定设置
                self.openWithAppleScript(permission: permission) { success in
                    result(success)
                }
            }
        }
    }
    
    /// 使用AppleScript打开特定权限设置（作为备选方案）
    private func openWithAppleScript(permission: String, completion: @escaping (Bool) -> Void) {
        var scriptCommand = ""
        
        switch permission {
        case "camera":
            scriptCommand = """
            tell application "System Preferences"
                activate
                set the current pane to pane id "com.apple.preference.security"
                reveal anchor "Privacy_Camera" of pane id "com.apple.preference.security"
            end tell
            """
        case "microphone":
            scriptCommand = """
            tell application "System Preferences"
                activate
                set the current pane to pane id "com.apple.preference.security"
                reveal anchor "Privacy_Microphone" of pane id "com.apple.preference.security"
            end tell
            """
        // 添加其他权限的AppleScript命令...
        default:
            scriptCommand = """
            tell application "System Preferences"
                activate
                set the current pane to pane id "com.apple.preference.security"
                reveal anchor "Privacy" of pane id "com.apple.preference.security"
            end tell
            """
        }
        
        let script = NSAppleScript(source: scriptCommand)
        var error: NSDictionary?
        script?.executeAndReturnError(&error)
        
        if let _ = error {
            completion(false)
        } else {
            completion(true)
        }
    }

    private func requestCameraPermission(result: @escaping FlutterResult){
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            // 如果已授权，直接返回已授权
            result("granted")
        case .denied:
            // 如果已拒绝，直接返回已拒绝
            result("denied")
        case .notDetermined:
            // 如果尚未决定，尝试请求权限
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        result("granted")
                    } else {
                        result("denied")
                    }
                }
            }
        case .restricted:
            // 如果受限制（例如家长控制），返回拒绝
            result("denied")
        @unknown default:
            result("error")
        }
    }

    private func requestNotificationPermission(result: @escaping FlutterResult){
        let notificationCenter = UNUserNotificationCenter.current()
        // 检查当前通知权限状态
        notificationCenter.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized:
                // 如果已授权，直接返回已授权
                result("granted")
            case .denied:
                // 如果已拒绝，直接返回已拒绝
                result("denied")
            case .notDetermined:
                // 如果尚未决定，尝试请求权限
                notificationCenter.requestAuthorization(options: [.alert, .sound, .badge]) { (granted, error) in
                    if granted {
                        result("granted")
                    } else if error != nil {
                        result("error")
                    } else {
                        result("denied")
                    }
                }
            case .provisional:
                // 如果是临时授权，返回临时授权
                result("provisional")
            @unknown default:
                result("error")
            }
        }
    }
    
    private func requestMicrophonePermission(result: @escaping FlutterResult){
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            // 如果已授权，直接返回已授权
            result("granted")
        case .denied:
            // 如果已拒绝，直接返回已拒绝
            result("denied")
        case .notDetermined:
            // 如果尚未决定，尝试请求权限
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async {
                    if granted {
                        result("granted")
                    } else {
                        result("denied")
                    }
                }
            }
        case .restricted:
            // 如果受限制（例如家长控制），返回拒绝
            result("denied")
        @unknown default:
            result("error")
        }
    }


    // MARK: - 目录权限请求
    private func requestDirectoryAccess(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {

        DispatchQueue.main.async {[weak self] in

            guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "参数错误", details: nil))
                return
            }

            let expandedPath = (path as NSString).expandingTildeInPath
            guard FileManager.default.fileExists(atPath: expandedPath) else {
                result(FlutterError(code: "PATH_NOT_EXIST", message: "路径不存在", details: nil))
                return
            }

            let dirURL = URL(fileURLWithPath:expandedPath, isDirectory: true)

            let panel = NSOpenPanel()

            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.message = "请选择要授权的目录"
            panel.prompt = "授权访问"
            panel.directoryURL = dirURL
            // 激活应用至前台（关键设置）
            NSApp.activate(ignoringOtherApps: true)
            if let window = NSApp.mainWindow {
                panel.beginSheetModal(for: window) {[weak self] response in
                    guard response == .OK, let url = panel.url else {
                        result(["granted": false])
                        return
                    }

                    do {
                        let bookmarkData = try url.bookmarkData(
                            options: [.withSecurityScope],
                            includingResourceValuesForKeys: nil
                        )

                        self?.saveBookmark(url: url, data: bookmarkData)
                        result(["granted": true])
                    } catch {
                        result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
                    }

                }
                panel.level = .floating
                panel.makeKeyAndOrderFront(self)
            } else {
                let response = panel.runModal()
                guard response == .OK, let url = panel.url else {
                    result(["granted": false])
                    return
                }

                do {
                    let bookmarkData = try url.bookmarkData(
                        options: [.withSecurityScope],
                        includingResourceValuesForKeys: nil
                    )

                    self?.saveBookmark(url: url, data: bookmarkData)
                    result(["granted": true])
                } catch {
                    result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
                }

            }
        }


        //        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
        //            result(FlutterError(code: "INVALID_ARGUMENT", message: "参数错误", details: nil))
        //            return
        //        }
        //
        //        let dirURL = URL(fileURLWithPath: (path as NSString).expandingTildeInPath, isDirectory: true)
        //
        //        // 配置 NSOpenPanel
        //        let panel = NSOpenPanel()
        //        panel.canChooseDirectories = true
        //        panel.canChooseFiles = false
        //
        //        panel.message = "请选择要授权的目录"
        //        panel.prompt = "授权访问"
        //        panel.directoryURL = dirURL
        //
        //        panel.begin { [weak self] response in
        //            guard response == .OK, let url = panel.url else {
        //                result(["granted": false])
        //                return
        //            }
        //
        //            do {
        //                let bookmarkData = try url.bookmarkData(
        //                    options: [.withSecurityScope],
        //                    includingResourceValuesForKeys: nil
        //                )
        //
        //                self?.saveBookmark(url: url, data: bookmarkData)
        //                result(["granted": true])
        //            } catch {
        //                result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
        //            }
        //        }
    }

    // MARK: - 文件读写权限请求处理
    private func handleFileRequestAccess(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        let path = args?["path"] as? String
        let write = args?["write"] as? Bool ?? false

        let panel = NSOpenPanel().configure(write: write)
        if let path = path {
            panel.directoryURL = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else {
                result(["granted": false])
                return
            }

            do {
                let bookmark = try url.bookmarkData(options: .withSecurityScope)
                self?.saveBookmark(url: url, data: bookmark)
                result(["granted": true])
            } catch {
                result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
            }
        }
    }


    // 检查目录读写权限
    private func handleCheckAccess(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "参数错误", details: nil))
            return
        }

        let dirURL = URL(fileURLWithPath: (path as NSString).expandingTildeInPath, isDirectory: true)
        result(["granted": checkAccessStatus(for: dirURL)])
    }



    // 检查文件读写权限
    private func handleFileCheckAccess(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "缺少路径参数", details: nil))
            return
        }

        let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        result(["granted": checkAccess(for: url)])
    }


    // MARK: - 安全作用域管理
    // 启动
    private func handleStartAccessing(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "缺少路径参数", details: nil))
            return
        }

        let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        guard let bookmarkData = bookmarks[url.path] else {
            result(FlutterError(code: "NO_BOOKMARK", message: "未找到书签数据", details: nil))
            return
        }

        var isStale = false
        do {
            let resolvedUrl = try URL(resolvingBookmarkData: bookmarkData,
                                      options: .withSecurityScope,
                                      relativeTo: nil,
                                      bookmarkDataIsStale: &isStale)

            if isStale {
                try refreshBookmark(for: resolvedUrl)
            }

            if resolvedUrl.startAccessingSecurityScopedResource() {
                activeURLs.append(resolvedUrl)
                result(nil)
            } else {
                result(FlutterError(code: "ACCESS_FAILED", message: "无法启动安全作用域", details: nil))
            }
        } catch {
            result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
        }
    }

    // 停止
    private func handleStopAccessing(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "缺少路径参数", details: nil))
            return
        }

        let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        if let index = activeURLs.firstIndex(of: url) {
            url.stopAccessingSecurityScopedResource()
            activeURLs.remove(at: index)
        }
        result(nil)
    }


    // MARK: - 工具方法
    private func checkAccess(for url: URL) -> Bool {
        guard let bookmarkData = bookmarks[url.path] else { return false }

        var isStale = false
        do {
            let resolvedUrl = try URL(resolvingBookmarkData: bookmarkData,
                                      options: .withSecurityScope,
                                      relativeTo: nil,
                                      bookmarkDataIsStale: &isStale)

            if isStale {
                try refreshBookmark(for: resolvedUrl)
            }

            return resolvedUrl.startAccessingSecurityScopedResource()
        } catch {
            return false
        }
    }

    // MARK: - 核心工具方法
    private func checkAccessStatus(for url: URL) -> Bool {
        guard let bookmarkData = bookmarks[url.path] else { return false }

        var isStale = false
        do {
            let resolvedURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            if isStale {
                try refreshBookmark(for: resolvedURL)
            }
            return resolvedURL.startAccessingSecurityScopedResource()
        } catch {
            return false
        }
    }

    // 刷新书签
    private func refreshBookmark(for url: URL) throws {
        let newBookmark = try url.bookmarkData(options: .withSecurityScope)
        bookmarks[url.path] = newBookmark
        saveBookmarks()
    }

    // 保存书签
    private func saveBookmark(url: URL, data: Data) {
        bookmarks[url.path] = data
        saveBookmarks()
    }

    // 加载书签
    private func loadBookmarks() {
        bookmarks = UserDefaults.standard.dictionary(forKey: "macos_file_access_bookmarks") as? [String: Data] ?? [:]
    }

    // 保存书签
    private func saveBookmarks() {
        UserDefaults.standard.set(bookmarks, forKey: "macos_file_access_bookmarks")
    }

    // 释放所有安全作用域
    deinit {
        activeURLs.forEach { url in
            url.stopAccessingSecurityScopedResource()
        }
        activeURLs.removeAll()
    }
}

extension NSOpenPanel {
    fileprivate func configure(write: Bool) -> Self {
        self.canChooseFiles = !write
        self.canChooseDirectories = true
        self.canCreateDirectories = write
        self.allowsMultipleSelection = false
        self.prompt = write ? "选择保存位置" : "选择访问目录"
        self.message = write ? "请授权文件写入权限" : "请授权文件读取权限"
        return self
    }
}
