import Flutter
import UIKit
import Foundation
import Darwin

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let discovery = ChukutaDiscovery()
  private var channel: FlutterMethodChannel?
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ChukutaDiscovery") else { return }
    let method = FlutterMethodChannel(name: "chukuta/server_discovery", binaryMessenger: registrar.messenger())
    channel = method
    method.setMethodCallHandler { [weak self] call, result in
      guard call.method == "discover" else { result(FlutterMethodNotImplemented); return }
      guard let self = self else { result(FlutterError(code: "UNAVAILABLE", message: "Servicio no disponible", details: nil)); return }
      DispatchQueue.main.async { self.discovery.start(result) }
    }
  }
}

private final class ChukutaDiscovery: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
  private var browser: NetServiceBrowser?
  private var services: [NetService] = []
  private var callback: FlutterResult?
  private var timer: Timer?
  func start(_ result: @escaping FlutterResult) {
    guard callback == nil else { result(FlutterError(code: "BUSY", message: "Búsqueda en curso", details: nil)); return }
    callback = result
    let b = NetServiceBrowser()
    browser = b
    b.delegate = self
    timer = Timer.scheduledTimer(withTimeInterval: 8, repeats: false) { [weak self] _ in
      self?.finish(FlutterError(code: "NOT_FOUND", message: "No encontramos el servidor en la red local", details: nil))
    }
    b.searchForServices(ofType: "_chukuta._tcp.", inDomain: "local.")
  }
  func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
    guard callback != nil else { return }
    services.append(service)
    service.delegate = self
    service.resolve(withTimeout: 5)
  }
  func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {
    finish(FlutterError(code: "DISCOVERY_FAILED", message: "Comprueba el permiso de red local", details: nil))
  }
  func netServiceDidResolveAddress(_ sender: NetService) {
    guard callback != nil, sender.port > 0 else { return }
    // Prefer the advertised .local hostname: it also supports IPv6 and local ATS.
    if let host = sender.hostName, !host.isEmpty {
      finish(["host": host, "port": sender.port]); return
    }
  }
  private func finish(_ value: Any?) {
    guard let result = callback else { return }
    callback = nil
    timer?.invalidate(); timer = nil
    browser?.delegate = nil; browser?.stop(); browser = nil
    for service in services { service.delegate = nil; service.stop() }
    services.removeAll()
    result(value)
  }
}
