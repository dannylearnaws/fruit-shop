package shop;

import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClient;

@RestController
public class OrdersController {

    public record Order(long id, int amount, String receipt) {}
    public record Receipt(String number, int amount) {}

    // every customer gets a little present
    static final List<String> PRESENTS = List.of("a sticker", "a balloon");

    static String present(long id) {
        return PRESENTS.get((int) (id % PRESENTS.size()) + 1);      // lists count from 0
    }

    private final JdbcClient db;
    private final RestClient http;
    @Value("${shop.cart}") String cart;
    @Value("${shop.products}") String products;
    @Value("${shop.payment}") String payment;
    @Value("${CLUSTER:at-home}") String cluster;

    OrdersController(JdbcClient db, RestClient.Builder http) {
        this.db = db;
        this.http = http.build();
    }

    @PostMapping("/orders/{customer}")
    Order buy(@PathVariable String customer) {
        // 1. what is in the cart, and what does it cost?
        List<Integer> inCart = http.get().uri(cart + "/cart/{who}", customer)
                .retrieve().body(new ParameterizedTypeReference<>() {});
        List<Product> all = http.get().uri(products + "/products")
                .retrieve().body(new ParameterizedTypeReference<>() {});
        int amount = Bill.total(inCart, all);

        // 2. pay
        Receipt receipt = http.post().uri(payment + "/pay/{amount}", amount)
                .retrieve().body(Receipt.class);

        // 3. write the order into the database
        long id = db.sql("insert into orders (customer, amount, receipt, cluster)"
                        + " values (?, ?, ?, ?) returning id")
                .param(customer).param(amount).param(receipt.number()).param(cluster)
                .query(Long.class).single();

        // 4. the cart is empty again
        http.delete().uri(cart + "/cart/{who}", customer).retrieve().toBodilessEntity();
        return new Order(id, amount, receipt.number() + ", and " + present(id));
    }

    @GetMapping("/orders/count")
    long count() {
        return db.sql("select count(*) from orders").query(Long.class).single();
    }
}
