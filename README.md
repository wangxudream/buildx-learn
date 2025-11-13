# Hello Buildx Java项目

这是一个简单的Java项目，使用JDK11，输出"hello buildx"。

## 项目结构

```
.
├── src/main/java/com/example/HelloBuildx.java
├── Dockerfile
├── pom.xml
└── README.md
```

## 运行方式

### 1. 直接运行Java程序

```bash
# 编译
javac -d . src/main/java/com/example/HelloBuildx.java

# 运行
java com.example.HelloBuildx
```

### 2. 使用Maven

```bash
# 编译
mvn compile

# 运行
mvn exec:java -Dexec.mainClass="com.example.HelloBuildx"
```

### 3. 使用Docker构建

```bash
# 单架构构建
docker build -t hello-buildx .

# 多架构构建（使用buildx）
sudo docker buildx build --platform linux/amd64,linux/arm64 -t hello-buildx:latest .
```

## 输出

程序运行后会输出：
```
hello buildx
```
