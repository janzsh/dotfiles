{ pkgs, ... }:

{
  # GraalVM CE como JDK (fija JAVA_HOME): JVM normal para el día a día y
  # native-image para compilar Spring Boot a nativo (-Pnative / nativeCompile).
  programs.java = {
    enable = true;
    package = pkgs.graalvmPackages.graalvm-ce;
  };
  # Por si el proyecto no trae mvnw/gradlew.
  home.packages = [ pkgs.maven pkgs.gradle ];
}
