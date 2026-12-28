package com.solodevabu.ni_media

import android.os.Process
import kotlin.test.Test

class ProbeTest {
    @Test fun a() {}

    @Test fun killsTheProcess() {
        Process.killProcess(Process.myPid())
        Thread.sleep(5000)
    }
}
