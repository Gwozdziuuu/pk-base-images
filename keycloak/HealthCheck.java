import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

/**
 * Docker HEALTHCHECK of the Keycloak image (no shell, no curl - only the JRE).
 * GET http://127.0.0.1:9000/auth/health/ready (management port, KC_HEALTH_ENABLED in the build):
 * exit 0 on 200, otherwise exit 1; the answer goes to stdout, so Docker keeps it in State.Health.Log.
 * Usage: java -cp /usr/share/keycloak/health HealthCheck [url]
 */
public class HealthCheck {

    public static void main(String[] args) {
        String url = args.length > 0 ? args[0] : "http://127.0.0.1:9000/auth/health/ready";
        try {
            HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3)).build();
            HttpResponse<String> response = client.send(
                    HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(5)).GET().build(),
                    HttpResponse.BodyHandlers.ofString());
            System.out.println(response.statusCode() + " " + response.body().replaceAll("\\s+", " "));
            System.exit(response.statusCode() == 200 ? 0 : 1);
        } catch (Exception e) {
            System.out.println(url + ": " + e);
            System.exit(1);
        }
    }
}
