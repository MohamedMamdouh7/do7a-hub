package com.do7a.hub

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.do7a.hub/saf_sync"
    private val prefsName = "do7a_saf_prefs"
    private val keyTreeUri = "saf_tree_uri"
    private val reqOpenTree = 4701

    private val targetFiles = setOf(
        "my_finance_summary.json",
        "habits360_summary.json",
        "cardmemo_summary.json",
        "do7a_knowledge_summary.json"
    )

    private var pendingPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFolder" -> {
                        pendingPickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                            addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                            )
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, reqOpenTree)
                    }

                    "getSavedFolder" -> {
                        val uriStr = getPrefs().getString(keyTreeUri, null)
                        if (uriStr.isNullOrEmpty()) {
                            result.success(null)
                        } else {
                            result.success(
                                mapOf(
                                    "uri" to uriStr,
                                    "name" to extractFolderName(Uri.parse(uriStr))
                                )
                            )
                        }
                    }

                    "readSummaries" -> {
                        val uriStr = getPrefs().getString(keyTreeUri, null)
                        if (uriStr.isNullOrEmpty()) {
                            result.success(emptyMap<String, String>())
                            return@setMethodCallHandler
                        }
                        try {
                            val data = readSummaryFiles(Uri.parse(uriStr))
                            result.success(data)
                        } catch (e: Exception) {
                            result.error("SAF_READ_ERROR", e.message ?: "Failed to read folder", null)
                        }
                    }

                    "clearFolder" -> {
                        getPrefs().edit().remove(keyTreeUri).apply()
                        result.success(true)
                    }

                    "launchApp" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val keyword = call.argument<String>("keyword") ?: ""
                        try {
                            var launchIntent: Intent? = if (pkg.isNotBlank()) {
                                packageManager.getLaunchIntentForPackage(pkg)
                            } else null

                            if (launchIntent == null && keyword.isNotBlank()) {
                                val probe = Intent(Intent.ACTION_MAIN).apply {
                                    addCategory(Intent.CATEGORY_LAUNCHER)
                                }
                                val kwList = keyword.lowercase().split(",").map { it.trim() }.filter { it.isNotEmpty() }
                                val matches = packageManager.queryIntentActivities(probe, 0)
                                for (ri in matches) {
                                    val label = ri.loadLabel(packageManager).toString().lowercase()
                                    val pName = ri.activityInfo.packageName.lowercase()
                                    if (pName != packageName && kwList.any { label.contains(it) || pName.contains(it) }) {
                                        launchIntent = packageManager.getLaunchIntentForPackage(ri.activityInfo.packageName)
                                        if (launchIntent != null) break
                                    }
                                }
                            }

                            if (launchIntent != null) {
                                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(launchIntent)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    "updateWidget" -> {
                        val title = call.argument<String>("title") ?: "Do7a Hub"
                        val streakDays = call.argument<Int>("streakDays") ?: 0
                        val todayPct = call.argument<Int>("todayPct") ?: 0
                        val netBalance = call.argument<String>("netBalance") ?: "••••"
                        val updatedLabel = call.argument<String>("updatedLabel") ?: "--:--"
                        getPrefs().edit()
                            .putString(Do7aHubWidgetProvider.KEY_TITLE, title)
                            .putInt(Do7aHubWidgetProvider.KEY_STREAK, streakDays)
                            .putInt(Do7aHubWidgetProvider.KEY_TODAY_PCT, todayPct)
                            .putString(Do7aHubWidgetProvider.KEY_NET, netBalance)
                            .putString(Do7aHubWidgetProvider.KEY_UPDATED, updatedLabel)
                            .apply()
                        Do7aHubWidgetProvider.updateAllWidgets(this)
                        result.success(true)
                    }

                    "consumeShortcutAction" -> {
                        val action = intent?.getStringExtra("shortcut_action")
                        if (!action.isNullOrEmpty()) {
                            intent?.removeExtra("shortcut_action")
                        }
                        result.success(action)
                    }

                    "writeBackupFile" -> {
                        val uriStr = getPrefs().getString(keyTreeUri, null)
                        val fileName = call.argument<String>("fileName") ?: "do7a_hub_backup.json"
                        val content = call.argument<String>("content") ?: ""
                        if (uriStr.isNullOrEmpty() || content.isEmpty()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val ok = writeFileToTree(Uri.parse(uriStr), fileName, content)
                            result.success(ok)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqOpenTree) {
            val cb = pendingPickResult
            pendingPickResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val treeUri = data.data!!
                try {
                    val flags = data.flags and (
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                        )
                    contentResolver.takePersistableUriPermission(
                        treeUri,
                        if (flags != 0) flags else Intent.FLAG_GRANT_READ_URI_PERMISSION
                    )
                } catch (_: SecurityException) {
                    // Best-effort persist
                }
                getPrefs().edit().putString(keyTreeUri, treeUri.toString()).apply()
                cb?.success(
                    mapOf(
                        "uri" to treeUri.toString(),
                        "name" to extractFolderName(treeUri)
                    )
                )
            } else {
                cb?.success(null)
            }
        }
    }

    private fun getPrefs() = getSharedPreferences(prefsName, Context.MODE_PRIVATE)

    private fun extractFolderName(uri: Uri): String {
        val docId = try {
            DocumentsContract.getTreeDocumentId(uri)
        } catch (_: Exception) {
            uri.lastPathSegment ?: "Do7aHubSync"
        }
        return docId.substringAfterLast('/').substringAfterLast(':').ifEmpty { "Do7aHubSync" }
    }

    private fun readSummaryFiles(treeUri: Uri): Map<String, String> {
        val results = mutableMapOf<String, String>()
        val parentDocId = DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME
        )
        contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            while (cursor.moveToNext()) {
                val docId = cursor.getString(idIdx)
                val name = cursor.getString(nameIdx) ?: continue
                if (name in targetFiles) {
                    val fileUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                    contentResolver.openInputStream(fileUri)?.bufferedReader()?.use { reader ->
                        results[name] = reader.readText()
                    }
                }
            }
        }
        return results
    }

    private fun writeFileToTree(treeUri: Uri, fileName: String, content: String): Boolean {
        val parentDocId = DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME
        )
        var existingUri: Uri? = null
        contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            while (cursor.moveToNext()) {
                val name = cursor.getString(nameIdx) ?: continue
                if (name == fileName) {
                    existingUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, cursor.getString(idIdx))
                    break
                }
            }
        }
        val targetUri = existingUri ?: run {
            val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentDocId)
            DocumentsContract.createDocument(contentResolver, parentUri, "application/json", fileName)
        } ?: return false

        contentResolver.openOutputStream(targetUri, "wt")?.use { out ->
            out.write(content.toByteArray(Charsets.UTF_8))
            out.flush()
        } ?: return false
        return true
    }
}
