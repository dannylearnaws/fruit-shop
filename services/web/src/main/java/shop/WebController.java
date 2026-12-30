package shop;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClient;

@RestController
public class WebController {

    public record Info(String cluster, String pod, String version) {}

    private final RestClient http;
    @Value("${shop.products}") String products;
    @Value("${shop.cart}") String cart;
    @Value("${shop.orders}") String orders;
    @Value("${CLUSTER:at-home}") String cluster;
    @Value("${HOSTNAME:my-computer}") String pod;
    @Value("${VERSION:0}") String version;

    WebController(RestClient.Builder http) {
        this.http = http.build();
    }

    // who has answered? The page shows it at the bottom.
    @GetMapping("/api/info")
    Info info() {
        return new Info(cluster, pod, version);
    }

    @GetMapping(value = "/api/products", produces = "application/json")
    String products() {
        return http.get().uri(products + "/products").retrieve().body(String.class);
    }

    @GetMapping(value = "/api/cart/{customer}", produces = "application/json")
    String cart(@PathVariable String customer) {
        return http.get().uri(cart + "/cart/{who}", customer).retrieve().body(String.class);
    }

    @PostMapping("/api/cart/{customer}/{product}")
    void add(@PathVariable String customer, @PathVariable int product) {
        http.post().uri(cart + "/cart/{who}/{what}", customer, product)
                .retrieve().toBodilessEntity();
    }

    @PostMapping(value = "/api/buy/{customer}", produces = "application/json")
    String buy(@PathVariable String customer) {
        return http.post().uri(orders + "/orders/{who}", customer).retrieve().body(String.class);
    }

    @GetMapping("/api/orders/count")
    String count() {
        return http.get().uri(orders + "/orders/count").retrieve().body(String.class);
    }
}
