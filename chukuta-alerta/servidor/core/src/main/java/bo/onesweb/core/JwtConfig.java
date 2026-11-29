package bo.onesweb.core;

import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.core.*;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;

@Configuration
public class JwtConfig {

    @Bean
    public JwtDecoder decodificadorJwtCore(
            @Value("${PERFIL_JWT_KEY_B64:}") String claveConfigurada) {

        byte[] clave;
        try {
            clave = Base64.getDecoder().decode(claveConfigurada);
        } catch (IllegalArgumentException error) {
            throw new IllegalStateException("Clave JWT mal configurada");
        }
        if (clave.length < 32) {
            throw new IllegalStateException("Falta una clave JWT valida");
        }

        NimbusJwtDecoder decoder = NimbusJwtDecoder
            .withSecretKey(new SecretKeySpec(clave, "HmacSHA256"))
            .macAlgorithm(MacAlgorithm.HS256)
            .build();

        OAuth2TokenValidator<Jwt> requisitos = token -> {
            Instant emitido = token.getIssuedAt();
            Instant vence = token.getExpiresAt();
            String sujeto = token.getSubject();

            boolean valido =
                sujeto != null && sujeto.matches("[1-9][0-9]*")
                && token.getAudience() != null
                && token.getAudience().contains("chukuta-perfil")
                && emitido != null && vence != null
                && vence.isAfter(emitido)
                && !emitido.isAfter(Instant.now().plusSeconds(30))
                && !vence.isAfter(emitido.plusSeconds(3600));

            return valido
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error(
                    "invalid_token", "Token incompatible con el servidor", null));
        };

        decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<Jwt>(
            new JwtIssuerValidator("chukuta-login"),
            new JwtTimestampValidator(Duration.ofSeconds(30)),
            requisitos
        ));
        return decoder;
    }
}
