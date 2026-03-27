import org.apache.camel.builder.RouteBuilder;
import org.springframework.stereotype.Component;

@Component
public class Route extends RouteBuilder {

    @Override
    public void configure() throws Exception {
        // TODO: replace with route that reproduces the issue
        from("timer:test?period=5000")
            .setBody(constant("Hello from Camel Spring Boot reproducer"))
            .to("log:reproducer?showAll=true");
    }
}
