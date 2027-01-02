pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "apptrace"

include(
    ":core:common",
    ":core:export",
    ":core:platform",
    ":core:ui",
    ":core:network",
    ":core:service",
    ":domain",
    ":data",
    ":feature",
    ":feature:activity",
    ":feature:event",
    ":feature:mock",
    ":feature:db",
    ":feature:settings",
    ":feature:inspector",
    ":feature:detail",
    ":feature:curl",
    ":feature:logcat",
    ":feature:leaks",
    ":feature:lifecycle",
    ":feature:recomposition",
    ":feature:tools",
    ":feature:webview",
    ":feature:mockstudio",
    ":feature:profiler",
    ":apptrace",
    ":apptrace-no-op",
    ":Android",
    ":IOS",
)

