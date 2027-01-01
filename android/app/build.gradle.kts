plugins { id("com.android.application") }

// Release signing: a keystore kept outside the repository (default ~/.config/nab-repumped/release.jks, its password in release.pass
// next to it; or NAB_RELEASE_KEYSTORE / NAB_RELEASE_PASSFILE). Every published APK must be signed with the same key, or players
// have to uninstall (and lose their settings) to update. Without the keystore, assembleRelease builds an unsigned APK.
val releaseKeystore = file(System.getenv("NAB_RELEASE_KEYSTORE") ?: "${System.getProperty("user.home")}/.config/nab-repumped/release.jks")
val releasePassFile = file(System.getenv("NAB_RELEASE_PASSFILE") ?: "${releaseKeystore.parent}/release.pass")

android {
    namespace = "org.nabrepumped"
    compileSdk = 35
    buildToolsVersion = "35.0.0"
    ndkVersion = "27.2.12479018"
    defaultConfig {
        applicationId = "org.nabrepumped"
        minSdk = (project.findProperty("nerfMinSdk") as String? ?: "29").toInt()
        targetSdk = (project.findProperty("nerfTargetSdk") as String? ?: "34").toInt()
        // -PnerfVersionName=0.1.0 -PnerfVersionCode=1 (scripts/android-release.sh passes the release tag)
        versionCode = (project.findProperty("nerfVersionCode") as String? ?: "1").toInt()
        versionName = project.findProperty("nerfVersionName") as String? ?: "0.0.0-dev"
    }
    signingConfigs {
        if (releaseKeystore.isFile && releasePassFile.isFile) create("release") {
            storeFile = releaseKeystore; storePassword = releasePassFile.readText().trim()
            keyAlias = "nab-repumped"; keyPassword = releasePassFile.readText().trim()
        }
    }
    // the glibc loader, our libraries and modules ship as lib*.so files and must be extracted to the (executable) native library directory
    // never strip: the glibc payload (loader, libc, gconv modules, our modules) must reach the device byte for byte; AGP's strip broke glibc's gconv modules
    packaging { jniLibs { useLegacyPackaging = true; keepDebugSymbols += setOf("**/*.so") } }
    buildTypes {
        debug { isMinifyEnabled = false; applicationIdSuffix = project.findProperty("nerfDebugSuffix") as String? ?: "" }   // -PnerfDebugSuffix=.dl: a debug build that installs beside the player's app, with its own settings
        release { isMinifyEnabled = false; signingConfig = signingConfigs.findByName("release") }
    }
    // src/nab-res: the launcher icon, generated from the player's nerf.exe by tools/android_icon.py (game artwork: never committed)
    sourceSets["main"].res.srcDirs("src/main/res", "src/nab-res")
}
