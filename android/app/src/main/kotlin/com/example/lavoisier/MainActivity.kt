package com.example.lavoisier

import android.content.pm.ApplicationInfo
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyPairGenerator
import java.security.KeyStore
import javax.crypto.Cipher

class MainActivity : FlutterActivity() {
    private val alias = "lavoisier.precomelhor"

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        if ((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) == 0) return
        MethodChannel(engine.dartExecutor.binaryMessenger, "lavoisier/precos")
            .setMethodCallHandler { call, result ->
                val dir = noBackupFilesDir
                try {
                    when (call.method) {
                        "preparar" -> {
                            val pedido = File(dir, "preparar")
                            val modo = if (pedido.exists()) pedido.readText().trim() else ""
                            if (modo.isNotEmpty()) pedido.delete()
                            if (modo == "publica") {
                                val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                                if (!ks.containsAlias(alias)) {
                                    val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_DECRYPT)
                                        .setKeySize(2048)
                                        .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_OAEP)
                                        .setDigests(KeyProperties.DIGEST_SHA1, KeyProperties.DIGEST_SHA256)
                                        .build()
                                    KeyPairGenerator.getInstance("RSA", "AndroidKeyStore").apply {
                                        initialize(spec)
                                        generateKeyPair()
                                    }
                                }
                                File(dir, "publica.der").writeBytes(ks.getCertificate(alias).publicKey.encoded)
                            }
                            result.success(modo)
                        }
                        "chave" -> {
                            val arquivo = File(dir, "precos.rsa")
                            if (!arquivo.exists()) {
                                result.success(null)
                            } else {
                                val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                                val cipher = Cipher.getInstance("RSA/ECB/OAEPWithSHA-1AndMGF1Padding")
                                cipher.init(Cipher.DECRYPT_MODE, ks.getKey(alias, null))
                                result.success(String(cipher.doFinal(Base64.decode(arquivo.readText(), Base64.DEFAULT)), Charsets.UTF_8))
                            }
                        }
                        "resultado" -> {
                            File(dir, "teste-precos").writeText(call.arguments.toString())
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("config", "Falha na configuração de preços", null)
                }
            }
    }
}
