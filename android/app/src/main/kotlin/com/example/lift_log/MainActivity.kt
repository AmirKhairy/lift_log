package com.amirkhairy.bulkito

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isAlive = true
    }

    override fun onDestroy() {
        isAlive = false
        super.onDestroy()
    }

    companion object {
        var isAlive: Boolean = false
    }
}
