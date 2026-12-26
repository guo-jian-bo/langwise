import Cocoa
import AVFoundation
import FlutterMacOS

public class WiseCameraPlugin: NSObject, FlutterPlugin, FlutterTexture, FlutterStreamHandler {
    
    public func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
        if latestBuffer == nil {
            return nil
        }
        return Unmanaged<CVPixelBuffer>.passRetained(latestBuffer)
    }
    
    private var homeViewController: HomeViewController?
    
    // Capture session of the camera
    var captureSession: AVCaptureSession?
    
    // The selected camera
    weak var device: AVCaptureDevice!
    
    // 图像数据发送到 texture
    var latestBuffer: CVImageBuffer!
    
    // 外接纹理注册
    let registry: FlutterTextureRegistry
    
    // 相机预览视图-外接纹理
    var textureId: Int64!
    
    // 回调相片路径
    var sink: FlutterEventSink!
    
    // What I had to do instead:
    private var photoOutput: Any?
    
    @available(macOS 10.15, *)
    var feedbackGenerator: AVCapturePhotoOutput? {
        get { return photoOutput as? AVCapturePhotoOutput }
        set { photoOutput = newValue }
    }
    
    // 停止
    private var stopped: Bool {
        return device == nil || captureSession == nil
    }
    
    // 暂停
    private var paused: Bool {
        return stopped && textureId != nil
    }
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "wise_camera", binaryMessenger: registrar.messenger)
        let instance = WiseCameraPlugin(textureRegistry: registrar.textures)
        registrar.addMethodCallDelegate(instance, channel: channel)
        let event = FlutterEventChannel(name:"dev.timelywise/wise_camera/event", binaryMessenger: registrar.messenger)
        event.setStreamHandler(instance)
    }
    
    
    // 注册外接纹理
    init(textureRegistry: FlutterTextureRegistry) {
        self.registry = textureRegistry
        super.init()
    }
    
    
    // 接收flutter端方法
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        print("原生method: \(call.method),arguments:\(String(describing: call.arguments))")
        switch call.method {
        case "getPlatformVersion":
            result("macOS " + ProcessInfo.processInfo.operatingSystemVersionString)
        case "state":
            checkPermission(call, result)
        case "request":
            requestPermission(call, result)
        case "getCameras":
            getCameras(call, result)
        case "start":
            start(call, result)
        case "takePhoto":
            takePhoto(call, result)
        case "pause":
            pause(result)
        case "stop":
            stop(result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // 可用相机列表
    public func getCameras(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let devices = AVCaptureDevice.devices(for: .video)
        let cameras = devices.map { device in
            return [
                "id": device.uniqueID,
                "name": device.localizedName,
                "position": positionToString(device.position)
            ]
        }
        result(cameras)
    }
    
    
    // 开始启动相机
    public func start(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        // 传入的摄像机唯一标识
        let deviceId = args?["deviceId"] as? String

        if (device != nil || captureSession != nil) {
            result(FlutterError(code: "ALREADY_STARTED_ERROR",
                                message: "ALREADY_STARTED_ERROR_MESSAGE",
                                details: nil))
            return
        }
        
        
        // 初始化外接纹理
        textureId = textureId ?? registry.register(self)
        
        // 设备选择逻辑
        if let deviceId = deviceId {
            guard let specifiedDevice = AVCaptureDevice(uniqueID: deviceId) else {
                result(FlutterError(code: "DEVICE_NOT_FOUND",
                                    message: "Camera \(deviceId) not available",
                                    details: nil))
                return
            }
            device = specifiedDevice
            print("选择的设备deviceId: \(String(describing: deviceId)),\(String(describing: device))")
        } else {
            let osVersion = ProcessInfo.processInfo.operatingSystemVersion
            print("系统版本: \(osVersion.majorVersion).\(osVersion.minorVersion).\(osVersion.patchVersion)")
            
            if ((Double(String("\((osVersion.majorVersion)).\(osVersion.minorVersion)")) ?? 15.0) >= 15) {
                // 10.14 的 API/适配外接摄像头
                device = AVCaptureDevice.devices(for: .video).first
                print("--原生初始化设备15.1, textureId: \(textureId ?? 0), device:\(String(describing: device))---")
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
        }
        
        
        if (device == nil) {
            result(FlutterError(code: "NO_CAMERA_ERROR",
                                message: "NO_CAMERA_ERROR_MESSAGE",
                                details: nil))
            return
        }
        
        
        captureSession = AVCaptureSession()
        
        device.addObserver(self, forKeyPath: #keyPath(AVCaptureDevice.torchMode), options: .new, context: nil)
        
        captureSession!.beginConfiguration()
        
        // 添加设备
        do {
            let input = try AVCaptureDeviceInput(device: device)
            captureSession!.addInput(input)
        } catch {
            result(FlutterError(
                code: "CAMERA_ERROR",
                message: error.localizedDescription, details: nil))
            return
        }
        captureSession!.sessionPreset = AVCaptureSession.Preset.photo
        
        // 添加视频数据输出.
        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue.main)
        captureSession!.addOutput(videoOutput)
        //               for connection in videoOutput.connections {
        //                   if position == .front && connection.isVideoMirroringSupported {
        //                       connection.isVideoMirrored = true
        //                   }
        //               }
        
        
        // 添加图片捕获
        
        // 开始捕捉
        if #available(macOS 10.15, *) {
            let output = AVCapturePhotoOutput()
            photoOutput = output
            output.isHighResolutionCaptureEnabled = true
            if captureSession!.canAddOutput(output) {
                captureSession!.addOutput(output)
                print("---原生添加捕捉输出---")
            }
            
        } else {
            // Fallback on earlier versions
        }
        
        captureSession!.commitConfiguration()
        // 启动捕捉
        captureSession!.startRunning()
        
        result(["textureId": textureId]) // 返回纹理ID给Flutter
    }
    
    // MARK: - 拍照功能
    // 开始启动相机
    public func takePhoto(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        
        guard let _ = captureSession else { return }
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
        
        print("原生去拍照啦")
        
        result(nil)
    }
    
    // 暂停
    func pause(_ result: FlutterResult) {
        if (paused || stopped) {
            result(nil)
            return
        }
        releaseCamera()
        result(nil)
    }
    
    // 停止
    func stop(_ result: FlutterResult) {
        if (!paused && stopped) {
            result(nil)
            
            return
        }
        releaseCamera()
        releaseTexture()
        result(nil)
    }
    
    // 释放相机
    private func releaseCamera() {
        guard let captureSession = captureSession else {
            return
        }
        
        captureSession.stopRunning()
        for input in captureSession.inputs {
            captureSession.removeInput(input)
        }
        for output in captureSession.outputs {
            captureSession.removeOutput(output)
        }
        device.removeObserver(self, forKeyPath: #keyPath(AVCaptureDevice.torchMode))
        
        latestBuffer = nil
        self.captureSession = nil
        device = nil
    }
    
    // 释放外接纹理
    private func releaseTexture() {
        registry.unregisterTexture(textureId)
        textureId = nil
    }
    
    // 检查视频权限
    func checkPermission(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        if #available(macOS 10.14, *) {
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            switch status {
            case .notDetermined:
                result(0)
            case .authorized:
                result(1)
            default:
                result(2)
            }
        } else {
            result(1)
        }
    }
    
    // 请求视频权限
    func requestPermission(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        if #available(macOS 10.14, *) {
            AVCaptureDevice.requestAccess(for: .video, completionHandler: { result($0) })
        } else {
            result(0)
        }
    }
    
    // 观察闪光灯状态
    public override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        switch keyPath {
        case "torchMode":
            // Off = 0, On = 1, Auto = 2
            let state = change?[.newKey] as? Int
            let event: [String: Any?] = ["name": "torchState", "data": state]
            sink?(event)
        default:
            break
        }
    }
    
    // 接收流事件
    // FlutterStreamHandler
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        sink = events
        return nil
    }
    
    // FlutterStreamHandler
    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        sink = nil
        return nil
    }
    
    // 摄像头位置转换
    private func positionToString(_ position: AVCaptureDevice.Position) -> String {
        switch position {
        case .back: return "back"
        case .front: return "front"
        case .unspecified: return "external"
        @unknown default: return "unknown"
        }
    }
    
}


extension WiseCameraPlugin: AVCaptureVideoDataOutputSampleBufferDelegate {
    
    // 实时捕获视频
    public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        //        print("实时捕获视频输出textureId:\(String(describing: textureId))")
        if textureId == nil {
            return
        }
        
        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }
        latestBuffer = imageBuffer
        // 更新外接纹理
        registry.textureFrameAvailable(textureId)
        // print("更新外接纹理1,latestBuffer:\(latestBuffer)")
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension WiseCameraPlugin: AVCapturePhotoCaptureDelegate {
    
    @available(macOS 10.15, *)
    public func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        print("捕捉图片")
        guard let imageData = photo.fileDataRepresentation() else {
            DispatchQueue.main.async {
                self.sink?(FlutterError(
                    code: "TAKE_PHOTO_ERROR",
                    message: error?.localizedDescription, details: nil))
            }
            return
        }
        
        // 保存照片或传回 Flutter
        let fileURL = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("photo_\(Date().timeIntervalSince1970).jpg")
        try? imageData.write(to: fileURL)
        print("照片已保存: \(fileURL.path)")
        DispatchQueue.main.async {
            self.sink?([
                "name": "photo",
                "filePath": fileURL.path,
                "image": imageData,
            ])
        }
    }
}
