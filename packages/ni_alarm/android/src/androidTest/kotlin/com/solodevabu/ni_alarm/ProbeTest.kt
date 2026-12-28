package com.solodevabu.ni_alarm

import kotlin.test.Test

class ProbeTest {
    @Test fun a() {}

    @Test fun crashesOnAnotherThread() {
        Thread { error("crash probe") }.start()
        Thread.sleep(5000)
    }

    @Test fun z() {}
}
