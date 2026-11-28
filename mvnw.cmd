@REM ------------------------------------------------------------------
@REM Maven Wrapper Start Up Batch script
@REM
@REM Required ENV vars:
@REM ------------------
@REM   JAVA_HOME - location of a JDK home dir
@REM
@REM Optional ENV vars
@REM -----------------
@REM   MAVEN_OPTS - parameters passed to the Java VM when running Maven
@REM     e.g. to debug Maven itself, use
@REM       set MAVEN_OPTS=-Xdebug -Xrunjdwp:transport=dt_socket,server=y,suspend=y,address=8000
@REM   MAVEN_SKIP_RC - flag to disable loading of mavenrc files
@REM ------------------------------------------------------------------

@echo off

@REM Enable delayed expansion for variables
setlocal enabledelayedexpansion

@REM Check if MAVEN_SKIP_RC is set
if not "%MAVEN_SKIP_RC%"=="" goto :skip_rc

@REM Load mavenrc files if they exist
if exist "%USERPROFILE%\.mavenrc" call "%USERPROFILE%\.mavenrc"
if exist "%HOME%\.mavenrc" call "%HOME%\.mavenrc"

:skip_rc

@REM Resolve MAVEN_HOME
set "MAVEN_HOME=%~dp0.."
if not exist "%MAVEN_HOME%\.mvn\wrapper\maven-wrapper.jar" (
    echo Error: Could not find maven-wrapper.jar in %MAVEN_HOME%\.mvn\wrapper\maven-wrapper.jar 1>&2
    echo Please run 'mvn -N io.takari:maven:wrapper' to generate the wrapper. 1>&2
    exit /b 1
)

@REM Find Java
if "%JAVA_HOME%"=="" (
    for %%X in (java.exe) do set "JAVA_HOME=%%~$PATH:X"
    if "%JAVA_HOME%"=="" (
        echo Error: JAVA_HOME is not set and no 'java' command could be found in your PATH. 1>&2
        echo Please set the JAVA_HOME variable in your environment to match the 1>&2
        echo location of your Java installation. 1>&2
        exit /b 1
    )
    @REM Strip java.exe from path
    set "JAVA_HOME=%JAVA_HOME:\bin\java.exe=%"
    set "JAVA_HOME=%JAVA_HOME:\jre\bin\java.exe=%"
)

@REM Verify JAVA_HOME
if not exist "%JAVA_HOME%\bin\java.exe" (
    if not exist "%JAVA_HOME%\jre\bin\java.exe" (
        echo Error: JAVA_HOME is set to an invalid directory. 1>&2
        echo JAVA_HOME = %JAVA_HOME% 1>&2
        echo Please set the JAVA_HOME variable in your environment to match the 1>&2
        echo location of your Java installation. 1>&2
        exit /b 1
    )
    set "JAVA_EXE=%JAVA_HOME%\jre\bin\java.exe"
) else (
    set "JAVA_EXE=%JAVA_HOME%\bin\java.exe"
)

@REM Execute Maven
set "MAVEN_WRAPPER_JAR=%MAVEN_HOME%\.mvn\wrapper\maven-wrapper.jar"
"%JAVA_EXE%" %MAVEN_OPTS% -classpath "%MAVEN_WRAPPER_JAR%" "-Dmaven.multiModuleProjectDirectory=%MAVEN_HOME%" org.apache.maven.wrapper.MavenWrapperMain %*