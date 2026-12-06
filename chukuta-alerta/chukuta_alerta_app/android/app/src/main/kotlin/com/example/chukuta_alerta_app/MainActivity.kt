package com.example.chukuta_alerta_app

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "chukuta/server_discovery")
            .setMethodCallHandler { call, result ->
                if (call.method == "discover") discover(result) else result.notImplemented()
            }
    }

    @Suppress("DEPRECATION")
    private fun discover(result: MethodChannel.Result) {
        val nsd = getSystemService(Context.NSD_SERVICE) as NsdManager
        val handler = Handler(Looper.getMainLooper())
        var done = false
        var resolving = false
        var started = false
        lateinit var listener: NsdManager.DiscoveryListener
        fun finish(host: String? = null, port: Int = 0) {
            if (done) return
            done = true
            if (started) try { nsd.stopServiceDiscovery(listener) } catch (_: Exception) {}
            if (host != null && port in 1..65535) result.success(mapOf("host" to host, "port" to port))
            else result.error("DISCOVERY_FAILED", "No se encontró _chukuta._tcp.local. Comprueba la red y el anuncio del servidor.", null)
        }
        listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(type: String) { handler.post { started = true; if (done) try { nsd.stopServiceDiscovery(this) } catch (_: Exception) {} } }
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, code: Int) { handler.post { finish() } }
            override fun onStopDiscoveryFailed(type: String, code: Int) {}
            override fun onServiceLost(service: NsdServiceInfo) {}
            override fun onServiceFound(service: NsdServiceInfo) {
                handler.post {
                    if (done || resolving) return@post
                    resolving = true
                    try {
                        nsd.resolveService(service, object : NsdManager.ResolveListener {
                            override fun onResolveFailed(info: NsdServiceInfo, code: Int) { handler.post { resolving = false } }
                            override fun onServiceResolved(info: NsdServiceInfo) { handler.post { finish(info.host?.hostAddress, info.port) } }
                        })
                    } catch (_: Exception) { resolving = false }
                }
            }
        }
        handler.postDelayed({ finish() }, 8000)
        try { nsd.discoverServices("_chukuta._tcp.", NsdManager.PROTOCOL_DNS_SD, listener) }
        catch (_: Exception) { finish() }
    }
}
