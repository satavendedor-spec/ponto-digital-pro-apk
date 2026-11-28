#!/usr/bin/env sh
set -e

APP_HOME=$(pwd)
JAVAC_CMD="javac"
if [ -n "$JAVA_HOME" ]; then
  JAVAC_CMD="$JAVA_HOME/bin/javac"
fi

WRAPPER_DIR="$APP_HOME/gradle/wrapper"
JAR_PATH="$WRAPPER_DIR/gradle-wrapper.jar"
CLASS_PATH="$WRAPPER_DIR/build"

mkdir -p "$CLASS_PATH"

cat << 'EOF' > "$CLASS_PATH/DownloadWrapper.java"
import java.io.*;
import java.net.*;
import java.nio.channels.*;
import java.nio.file.*;
import java.util.Properties;

public class DownloadWrapper {
    public static void main(String[] args) throws Exception {
        Path propsPath = Paths.get(args[0], "gradle-wrapper.properties");
        Properties props = new Properties();
        try (InputStream in = Files.newInputStream(propsPath)) {
            props.load(in);
        }
        String distUrl = props.getProperty("distributionUrl");
        String version = "8.7";
        if (distUrl != null && distUrl.contains("gradle-") && distUrl.contains("-")) {
            int start = distUrl.indexOf("gradle-") + 7;
            int end = distUrl.indexOf("-", start);
            if (end > start) {
                version = distUrl.substring(start, end);
            }
        }
        Path jarOut = Paths.get(args[0], "gradle-wrapper.jar");
        if (Files.exists(jarOut)) {
            return;
        }
        String rawUrl = "https://raw.githubusercontent.com/gradle/gradle/v" + version + "/gradle/wrapper/gradle-wrapper.jar";
        try (InputStream in = new URL(rawUrl).openStream()) {
            Files.copy(in, jarOut, StandardCopyOption.REPLACE_EXISTING);
        }
    }
}
EOF

"$JAVAC_CMD" "$CLASS_PATH/DownloadWrapper.java"
java -cp "$CLASS_PATH" DownloadWrapper "$WRAPPER_DIR"
rm -rf "$CLASS_PATH"

exec java -jar "$JAR_PATH" "$@"
