plugins { id("com.android.application"); id("org.jetbrains.kotlin.android") }

android {
    namespace = "com.jiangnanq.csmp"
    compileSdk = 36
    defaultConfig {
        applicationId = "com.jiangnanq.csmp"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
    }
    buildTypes {
        release {
            // 自己安装用；上架前要换成正式签名
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    // 数据与 iPhone 版共用一份，由 ios/tools/build_data.py 生成
    sourceSets["main"].assets.srcDir("../../ios/CSMPKeyboard/Data")
    // 词库不压缩，才能直接从安装包里映射
    androidResources { noCompress += listOf("lex", "dat") }
    dependenciesInfo { includeInApk = false }
}
kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }
dependencies {
    implementation(project(":engine"))
    implementation("androidx.recyclerview:recyclerview:1.4.0")
}

tasks.named("preBuild") {
    val data = file("../../ios/CSMPKeyboard/Data/main.lex")
    doFirst { check(data.exists()) { "缺少数据文件，先运行 python3 ios/tools/build_data.py" } }
}
