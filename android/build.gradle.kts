plugins {
    id("com.android.application") version "8.13.2" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
    id("org.jetbrains.kotlin.jvm") version "2.0.21" apply false
}

// 项目在 Dropbox/MEGA 同步目录里：编译中间文件放到系统缓存目录，免得几百 MB 一直同步
allprojects {
    layout.buildDirectory = File(System.getProperty("user.home"), "Library/Caches/csmp-android/${project.name}")
}
