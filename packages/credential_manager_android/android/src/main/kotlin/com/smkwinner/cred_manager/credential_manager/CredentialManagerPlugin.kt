package com.smkwinner.cred_manager.credential_manager

import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Intentionally empty. All Credential Manager logic lives in Dart, which calls `androidx.credentials`
 * directly through jnigen bindings. This class exists only so Flutter treats the plugin as having a
 * native Android part and includes its Gradle project (and therefore its dependencies).
 */
class CredentialManagerPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}
