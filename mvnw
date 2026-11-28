#!/bin/sh
#
# Licensed to the Apache Software Foundation (ASF) under one
# or more contributor license agreements.  See the NOTICE file
# distributed with this work for additional information
# regarding copyright ownership.  The ASF licenses this file
# to you under the Apache License, Version 2.0 (the
# "License"); you may not use this file except in compliance
# with the License.  You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing,
# software distributed under the License is distributed on an
# "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
# KIND, either express or implied.  See the License for the
# specific language governing permissions and limitations
# under the License.
#

# ------------------------------------------------------------------
# Maven Wrapper Start Up Batch script
#
# Required ENV vars:
# ------------------
#   JAVA_HOME - location of a JDK home dir
#
# Optional ENV vars
# -----------------
#   MAVEN_OPTS - parameters passed to the Java VM when running Maven
#     e.g. to debug Maven itself, use
#       export MAVEN_OPTS="-Xdebug -Xrunjdwp:transport=dt_socket,server=y,suspend=y,address=8000"
#   MAVEN_SKIP_RC - flag to disable loading of mavenrc files
# ------------------------------------------------------------------

if [ -z "$MAVEN_SKIP_RC" ] ; then

  if [ -f /usr/local/etc/mavenrc ] ; then
    . /usr/local/etc/mavenrc
  fi

  if [ -f /etc/mavenrc ] ; then
    . /etc/mavenrc
  fi

  if [ -f "$HOME/.mavenrc" ] ; then
    . "$HOME/.mavenrc"
  fi

fi

# OS specific support.  $var _must_ be set to either true or false.
cygwin=false;
darwin=false;
mingw=false
case "`uname`" in
  CYGWIN*) cygwin=true ;;
  MINGW*) mingw=true ;;
  Darwin*) darwin=true
esac

# For Cygwin, ensure paths are in UNIX format before anything is touched
if $cygwin ; then
  [ -n "$JAVA_HOME" ] && JAVA_HOME=`cygpath --unix "$JAVA_HOME"`
  [ -n "$CLASSPATH" ] && CLASSPATH=`cygpath --unix "$CLASSPATH"`
fi

# For MinGW, ensure paths are in UNIX format before anything is touched
if $mingw ; then
  [ -n "$JAVA_HOME" ] && JAVA_HOME=`cygpath --unix "$JAVA_HOME"`
  [ -n "$CLASSPATH" ] && CLASSPATH=`cygpath --unix "$CLASSPATH"`
fi

# Attempt to set MAVEN_HOME
# First try to use the environment variable
if [ -z "$MAVEN_HOME" ] ; then
  # Resolve links - $0 may be a link to the wrapper jar
  PRG="$0"
  while [ -h "$PRG" ] ; do
    ls=`ls -ld "$PRG"`
    link=`expr "$ls" : '.*-> \(.*\)$'`
    if expr "$ls" : '.*->.*' > /dev/null ; then
      PRG="$link"
    else
      PRG=`expr "$ls" : '\(.*\) ->.*'`
    fi
  done
  saveddir=`pwd`
  MAVEN_HOME=`dirname "$PRG"`/..
  MAVEN_HOME=`cd "$MAVEN_HOME" && pwd`
  cd "$saveddir"
fi

# For Cygwin, ensure MAVEN_HOME is in UNIX format
if $cygwin ; then
  MAVEN_HOME=`cygpath --unix "$MAVEN_HOME"`
fi

# For MinGW, ensure MAVEN_HOME is in UNIX format
if $mingw ; then
  MAVEN_HOME=`cygpath --unix "$MAVEN_HOME"`
fi

if [ -z "$JAVA_HOME" ] ; then
  if $darwin ; then
    if [ -x '/usr/libexec/java_home' ] ; then
      JAVA_HOME=`/usr/libexec/java_home`
    elif [ -d "/System/Library/Frameworks/JavaVM.framework/Versions/Current/Commands" ] ; then
      JAVA_HOME="/System/Library/Frameworks/JavaVM.framework/Versions/Current/Commands"
    fi
  else
    JAVA_PATH=`which java 2>/dev/null`
    if [ -n "$JAVA_PATH" ] ; then
      JAVA_HOME=`dirname "$JAVA_PATH"`/..
    fi
  fi
fi

if [ -z "$JAVA_HOME" ] ; then
  echo "Error: JAVA_HOME is not set and no 'java' command could be found in your PATH." 1>&2
  echo "Please set the JAVA_HOME variable in your environment to match the" 1>&2
  echo "location of your Java installation." 1>&2
  exit 1
fi

# If JAVA_HOME is set, we want to use that Java.
if [ ! -z "$JAVA_HOME" ] ; then
  if [ -f "$JAVA_HOME/bin/java" ] ; then
    JAVA_EXE="$JAVA_HOME/bin/java"
  elif [ -f "$JAVA_HOME/jre/bin/java" ] ; then
    JAVA_EXE="$JAVA_HOME/jre/bin/java"
  else
    echo "Error: JAVA_HOME is set to an invalid directory." 1>&2
    echo "JAVA_HOME = $JAVA_HOME" 1>&2
    echo "Please set the JAVA_HOME variable in your environment to match the" 1>&2
    echo "location of your Java installation." 1>&2
    exit 1
  fi
else
  JAVA_EXE="java"
fi

# Setup the classpath for the wrapper
MAVEN_WRAPPER_JAR="$MAVEN_HOME/.mvn/wrapper/maven-wrapper.jar"
if [ ! -f "$MAVEN_WRAPPER_JAR" ] ; then
  echo "Error: Could not find maven-wrapper.jar in $MAVEN_WRAPPER_JAR" 1>&2
  echo "Please run 'mvn -N io.takari:maven:wrapper' to generate the wrapper." 1>&2
  exit 1
fi

# Execute Maven
exec "$JAVA_EXE" $MAVEN_OPTS -classpath "$MAVEN_WRAPPER_JAR" "-Dmaven.multiModuleProjectDirectory=$MAVEN_HOME" org.apache.maven.wrapper.MavenWrapperMain "$@"