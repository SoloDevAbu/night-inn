package com.solodevabu.ni_alarm

/** The app's colors, from lib/design/night_palette.dart. */
internal object Palette {
    const val SKY_TOP = 0xFF141230.toInt()
    const val SKY_MIDDLE = 0xFF1E1A45.toInt()
    const val SKY_LOW = 0xFF2C2459.toInt()
    const val STAR = 0xFFE8E4FF.toInt()
    const val STAR_DIM = 0xFF7A71B0.toInt()
    const val MOON = 0xFFFFF1C2.toInt()
    const val WALL = 0xFF4B3B72.toInt()
    const val WALL_SHADE = 0xFF3A2D5C.toInt()
    const val ROOF = 0xFF8A3B5C.toInt()
    const val ROOF_SHADE = 0xFF6B2C4A.toInt()
    const val WOOD = 0xFF2A1F47.toInt()
    const val LAMP = 0xFFFFC857.toInt()
    const val LAMP_DIM = 0xFFD9923B.toInt()
    const val GROUND = 0xFF17231F.toInt()
    const val GRASS = 0xFF25402F.toInt()
    const val OUTLINE = 0xFF0D0B20.toInt()
    const val ACTION_SHADE = 0xFFB87328.toInt()
}

/** Draws in whole art pixels: x, y, width, height and color. */
internal fun interface PixelPen {
    fun rect(x: Int, y: Int, width: Int, height: Int, color: Int)
}

/**
 * The inn at dawn. The sun comes up behind it in [STEPS] steps while the alarm gets louder. The
 * upper half stays dark, because the time is written there.
 */
internal object DawnScene {
    /** The picture fits this many art pixels; any extra space is sky. */
    const val WIDTH = 72
    const val HEIGHT = 112
    const val STEPS = 12

    fun paint(pen: PixelPen, columns: Int, rows: Int, step: Int) {
        val ground = rows - 6
        paintSky(pen, columns, ground, step)
        paintSun(pen, columns / 2 + 21, ground + 8 - step * 3)
        pen.rect(0, ground, columns, rows - ground, Palette.GROUND)
        pen.rect(0, ground, columns, 1, Palette.GRASS)
        paintInn(pen, columns / 2 - 30, ground)
    }

    private fun paintSky(pen: PixelPen, columns: Int, ground: Int, step: Int) {
        pen.rect(0, 0, columns, ground, Palette.SKY_TOP)
        pen.rect(0, ground * 2 / 5, columns, ground - ground * 2 / 5, Palette.SKY_MIDDLE)
        pen.rect(0, ground * 3 / 5, columns, ground - ground * 3 / 5, Palette.SKY_LOW)
        for (star in 0 until columns * ground / 160) {
            // Scattered, but always in the same places.
            val x = (star * 47 + star * star * 13) % columns
            val y = (star * 31 + star * star * 7) % (ground * 3 / 5)
            // They go out one after another. Behind the time they are dim from the start.
            val isOut = star % STEPS < step || y < ground * 2 / 5
            pen.rect(x, y, 1, 1, if (isOut) Palette.STAR_DIM else Palette.STAR)
        }
        // The glow grows up from the ground.
        for ((height, color) in
            listOf(
                step * 2 to Palette.WALL,
                step * 3 / 2 to Palette.ROOF_SHADE,
                step to Palette.ROOF,
                step / 2 to Palette.LAMP_DIM,
            )) {
            if (height == 0) continue
            pen.rect(0, ground - height, columns, height, color)
            // A broken edge, like thin clouds.
            for (x in 0 until columns step 9) pen.rect(x, ground - height - 1, 4, 1, color)
        }
    }

    private fun paintSun(pen: PixelPen, centerX: Int, centerY: Int) {
        val halfWidths = intArrayOf(3, 5, 6, 7, 7, 8, 8, 8, 8, 8, 7, 7, 6, 5, 3)
        for ((row, half) in halfWidths.withIndex()) {
            val y = centerY - halfWidths.size / 2 + row
            pen.rect(centerX - half, y, half * 2, 1, if (row < 10) Palette.MOON else Palette.LAMP)
        }
    }

    /** The same house as on the title screen. */
    private fun paintInn(pen: PixelPen, x: Int, ground: Int) {
        pen.rect(x + 32, ground - 50, 5, 14, Palette.WALL_SHADE)
        for (row in 0 until 18) {
            val inset = 18 - row
            val color = if (row % 2 == 0) Palette.ROOF else Palette.ROOF_SHADE
            pen.rect(x + inset, ground - 48 + row, 44 - inset * 2, 1, color)
        }
        pen.rect(x + 3, ground - 30, 38, 30, Palette.WALL)
        pen.rect(x + 38, ground - 30, 3, 30, Palette.WALL_SHADE)
        pen.rect(x + 3, ground - 30, 38, 1, Palette.WOOD)
        pen.rect(x + 3, ground - 15, 38, 1, Palette.WOOD)
        for ((windowX, windowY) in listOf(8 to 26, 19 to 26, 30 to 26, 8 to 11, 30 to 11)) {
            pen.rect(x + windowX, ground - windowY, 6, 7, Palette.WOOD)
            pen.rect(x + windowX + 1, ground - windowY + 1, 4, 5, Palette.LAMP)
            pen.rect(x + windowX + 1, ground - windowY + 3, 4, 1, Palette.WOOD)
        }
        pen.rect(x + 18, ground - 12, 8, 12, Palette.WOOD)
        pen.rect(x + 19, ground - 11, 6, 11, Palette.ROOF_SHADE)
        pen.rect(x + 23, ground - 6, 1, 1, Palette.LAMP)
    }
}
