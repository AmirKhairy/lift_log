package com.amirkhairy.bulkito

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import com.airbnb.lottie.LottieAnimationView

class SplashActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (MainActivity.isAlive) {
            startActivity(
                Intent(this@SplashActivity, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                },
            )
            finish()
            return
        }

        setContentView(R.layout.activity_splash)

        val lottieAnimation = findViewById<LottieAnimationView>(R.id.lottieAnimation)

        // Start the animation
        lottieAnimation.playAnimation()

        // Navigate after exactly 3 seconds
        lottieAnimation.postDelayed({
            startActivity(Intent(this@SplashActivity, MainActivity::class.java))
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out)
            finish()
        }, 3000)
    }
}
