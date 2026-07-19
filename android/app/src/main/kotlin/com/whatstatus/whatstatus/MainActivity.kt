// Implements the "com.whatstatus/saf" platform channel: opens the SAF
// folder picker, checks/persists the grant, lists files in the granted
// tree, and reads a file's bytes. Backs SafChannel (lib/core/platform/saf_channel.dart).

package com.whatstatus.whatstatus

import android.app.Activity
import android.content.Intent
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.whatstatus/saf"
    private val openTreeRequestCode = 9821
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openDocumentTree" -> {
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        startActivityForResult(intent, openTreeRequestCode)
                    }

                    "hasPersistedPermission" -> {
                        val uriString = call.argument<String>("uri")
                        val granted = contentResolver.persistedUriPermissions.any {
                            it.uri.toString() == uriString && it.isReadPermission
                        }
                        result.success(granted)
                    }

                    "listFiles" -> {
                        val treeUriString = call.argument<String>("treeUri")
                        try {
                            val treeUri = Uri.parse(treeUriString)
                            val dir = DocumentFile.fromTreeUri(this, treeUri)
                            val files = dir?.listFiles()?.mapNotNull { f ->
                                if (f.isFile) {
                                    mapOf(
                                        "uri" to f.uri.toString(),
                                        "name" to (f.name ?: ""),
                                        "lastModified" to f.lastModified(),
                                    )
                                } else {
                                    null
                                }
                            } ?: emptyList()
                            result.success(files)
                        } catch (e: Exception) {
                            result.error("LIST_FAILED", e.message, null)
                        }
                    }

                    "readFileBytes" -> {
                        val uriString = call.argument<String>("uri")
                        try {
                            val uri = Uri.parse(uriString)
                            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                            if (bytes != null) {
                                result.success(bytes)
                            } else {
                                result.error("READ_FAILED", "Could not open input stream", null)
                            }
                        } catch (e: Exception) {
                            result.error("READ_FAILED", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == openTreeRequestCode) {
            val result = pendingResult
            pendingResult = null
            val treeUri = data?.data
            if (resultCode == Activity.RESULT_OK && treeUri != null) {
                contentResolver.takePersistableUriPermission(
                    treeUri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
                result?.success(treeUri.toString())
            } else {
                result?.success(null)
            }
        }
    }
}
