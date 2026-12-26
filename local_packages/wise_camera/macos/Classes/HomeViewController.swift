import FlutterMacOS
import Foundation

import AVFoundation

class HomeViewController: NSViewController {
    
    // MARK: - 属性
    private var cameraSession: AVCaptureSession?
    
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    // MARK: - 初始化配置
    // What I had to do instead:
    private var photoOutput: Any?
    
    @available(macOS 10.15, *)
    var feedbackGenerator: AVCapturePhotoOutput? {
        get { return photoOutput as? AVCapturePhotoOutput }
        set { photoOutput = newValue }
    }
    
    
    private var stillImageOutput: AVCaptureStillImageOutput?
    
    // 选中的摄像机
    weak var device: AVCaptureDevice!
    
    var _result:FlutterResult?
    
    // MARK: - 视图生命周期
    override func loadView() {
        super.loadView()
        print("---😆😆HomeViewController,loadWindow😆😆---")
        // ✅ 手动创建视图（必须实现）
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        self.view.wantsLayer = true // 允许使用 CALayer
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        print("---😆😆HomeViewController,viewDidLoad😆😆---")
        checkCameraPermission()
        addCloseButton()
        addTakeButton()
    }
    
    
    private func addCloseButton() {
        let button = NSButton(
            title: "关闭",
            target: self,
            action: #selector(closeButtonClicked)
        )
        button.frame = NSRect(x: 20, y: 20, width: 80, height: 30)
        self.view.addSubview(button)
    }
    
    
    private func addTakeButton() {
        let button = NSButton(
            title: "拍照",
            target: self,
            action: #selector(takePhotoButtonClicked)
        )
        button.frame = NSRect(x: 20, y: 100, width: 80, height: 30)
        self.view.addSubview(button)
    }
    
    @objc private func closeButtonClicked() {
        // ✅ 关闭模态窗口
        self.dismiss(nil)
    }
    
    
    @objc private func takePhotoButtonClicked() {
        // ✅ 关闭模态窗口
        takePhoto();
    }
    
    // MARK: - 相机逻辑
    private func checkCameraPermission() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            guard granted else {
                print("摄像头权限被拒绝")
                return
            }
            print("摄像头有权限")
            DispatchQueue.main.async {
                self?.setupCamera()
            }
        }
    }
    
    private func setupCamera() {
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        
        print("系统版本: \(osVersion.majorVersion).\(osVersion.minorVersion).\(osVersion.patchVersion)")
        cameraSession = AVCaptureSession()
        // 设置图片捕捉
        cameraSession!.sessionPreset = AVCaptureSession.Preset.photo
        
        if ((Double(String("\((osVersion.majorVersion)).\(osVersion.minorVersion)")) ?? 15.1) >= 15.1) {
            // 10.14 的 API/适配外接摄像头
            device = AVCaptureDevice.devices(for: .video).first
            print("--原生初始化设备15.1, device:\(String(describing: device))---")
        } else {
            // 10.15+ 的 API
            if #available(macOS 10.15, *) {
                // 10.15+ 的 API
                device = AVCaptureDevice.DiscoverySession(
                    deviceTypes: [.builtInWideAngleCamera],
                    mediaType: .video,
                    position: .back
                ).devices.first
                print("--原生初始化设备10.15, device:\(String(describing: device))---")
            } else {
                device = AVCaptureDevice.devices(for: .video).first
                print("--原生初始化设备, device:\(String(describing: device))---")
            }
        }
        
        
        do {
            // 添加输入设备
            let input = try AVCaptureDeviceInput(device: device)
            cameraSession!.addInput(input)
            // 创建预览层
            previewLayer = AVCaptureVideoPreviewLayer(session: cameraSession!)
            previewLayer?.videoGravity = .resizeAspectFill
            previewLayer?.frame = view.bounds
            view.layer = previewLayer
            
            if #available(macOS 10.15, *) {
                let output = AVCapturePhotoOutput()
                photoOutput = output
                output.isHighResolutionCaptureEnabled = true
                if cameraSession!.canAddOutput(output) {
                    cameraSession!.addOutput(output)
                    cameraSession!.commitConfiguration()
                    print("---原生开始捕捉---")
                    // 启动捕捉
                    cameraSession!.startRunning()
                }
                
            } else {
                // Fallback on earlier versions
            }
            
            
            
        } catch {
            print("相机初始化失败: \(error.localizedDescription)")
            guard let result = _result else {
                return
            }
            
            result(FlutterError(
                code: "CAMERA_ERROR",
                message: error.localizedDescription, details: nil))
            return
        }
    }
    
    // MARK: - 拍照功能
    func takePhoto() {
        guard let _ = cameraSession else { return }
        if #available(macOS 10.15, *) {
            /*
             启用某些照片功能（实时照片捕捉和高分辨率捕捉）需要重新配置捕捉渲染管道。要选择这些功能，请在调用您的 AVCaptureSession 对象的 startRunning() 方法之前设置 isHighResolutionCaptureEnabled 、 isLivePhotoCaptureEnabled 和 isLivePhotoAutoTrimmingEnabled 属性。在会话运行时更改任何这些属性会干扰捕捉渲染管道：实时照片捕捉正在进行时会立即结束，未完成的照片请求会中止，视频预览会暂时冻结。
             */
            let settings = AVCapturePhotoSettings()
            if #available(macOS 15.0, *) {
                settings.isShutterSoundSuppressionEnabled = true
                settings.isHighResolutionPhotoEnabled = true
            } else {
                // Fallback on earlier versions
            }
            (photoOutput! as! AVCapturePhotoOutput).capturePhoto(with: settings, delegate: self)
        } else {
            // Fallback on earlier versions
            print("不是10.15系统")
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension HomeViewController: AVCapturePhotoCaptureDelegate {
    
    @available(macOS 10.15, *)
    internal func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        print("实时捕捉图片")
        guard let imageData = photo.fileDataRepresentation() else { return }
        // 保存照片或传回 Flutter
        let fileURL = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("photo_\(Date().timeIntervalSince1970).jpg")
        try? imageData.write(to: fileURL)
        print("照片已保存: \(fileURL.path)")
    }
}
