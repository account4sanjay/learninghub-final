package com.learninghub.gateway.config;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.reactive.EnableWebFluxSecurity;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.authentication.ReactiveJwtAuthenticationConverterAdapter;
import org.springframework.security.web.server.SecurityWebFilterChain;
import org.springframework.security.web.server.header.XFrameOptionsServerHttpHeadersWriter;

/**
 * Every other route is left for its own backend service to authenticate/authorize (this gateway is
 * otherwise a pure router). /api/ops/** is the one exception: it proxies to ops-runner.py, a plain
 * host-level Python script with no auth of its own (see that file), so the gateway enforces the
 * admin-only check here, before the request ever leaves the container.
 *
 * Reactive (WebFlux) security, not the servlet DSL the other services use — spring-cloud-gateway
 * runs on Netty/WebFlux, not Spring MVC.
 */
@Configuration
@EnableWebFluxSecurity
public class SecurityConfig {

    @Bean
    public SecurityWebFilterChain filterChain(ServerHttpSecurity http) {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(SecurityConfig::extractRealmRoles);

        http
            .csrf(csrf -> csrf.disable())
            // Spring Security's default X-Frame-Options: DENY would silently block the admin
            // stress-test report (shown in an <iframe>) from ever rendering, even same-origin
            .headers(headers -> headers.frameOptions(frame -> frame.mode(XFrameOptionsServerHttpHeadersWriter.Mode.SAMEORIGIN)))
            .authorizeExchange(ex -> ex
                // the report is shown in an <iframe src="...">, which cannot send a bearer token
                // (same reasoning as /api/users/avatar/** elsewhere) — low-sensitivity read-only
                // performance-test output, so this one GET path is the exception
                .pathMatchers(org.springframework.http.HttpMethod.GET, "/api/ops/stress-test/report/**").permitAll()
                .pathMatchers("/api/ops/**").hasRole("admin")
                // Zipkin UI, also shown in an <iframe> (same bearer-token limitation), and its own
                // AJAX calls to /api/v2/** have no way to carry a token either — read-only trace
                // data, low sensitivity, same reasoning as the stress-test report above
                .pathMatchers("/zipkin/**", "/api/v2/**").permitAll()
                .anyExchange().permitAll())
            .oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> jwt.jwtAuthenticationConverter(new ReactiveJwtAuthenticationConverterAdapter(converter))));
        return http.build();
    }

    private static Collection<GrantedAuthority> extractRealmRoles(Jwt jwt) {
        Map<String, Object> realmAccess = jwt.getClaimAsMap("realm_access");
        if (realmAccess == null || !(realmAccess.get("roles") instanceof List<?> roles)) {
            return List.of();
        }
        return roles.stream()
                .map(Object::toString)
                .map(role -> (GrantedAuthority) new SimpleGrantedAuthority("ROLE_" + role))
                .collect(Collectors.toList());
    }
}
