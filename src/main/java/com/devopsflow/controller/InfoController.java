package com.devopsflow.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
public class InfoController {

    @Value("${spring.application.name:DevOpsFlow}")
    private String appName;

    @Value("${spring.application.version:1.0.0}")
    private String appVersion;

    @GetMapping("/info")
    public Map<String, String> info() {
        return Map.of("name", appName, "version", appVersion);
    }

}