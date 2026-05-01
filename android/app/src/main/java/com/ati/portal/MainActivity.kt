package com.ati.portal

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.ati.portal.feature.auth.LoginRoute
import com.ati.portal.ui.theme.CubisTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            CubisTheme {
                LoginRoute()
            }
        }
    }
}
