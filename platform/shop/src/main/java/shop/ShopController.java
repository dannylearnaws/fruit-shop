package shop;

import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ShopController {

    // the price is in cents
    record Fruit(int id, String name, String picture, int price) {}
    static final List<Fruit> FRUITS = List.of(
            new Fruit(1, "Apples", "🍎", 300),
            new Fruit(2, "Pears", "🍐", 400),
            new Fruit(3, "Bananas", "🍌", 200),
            new Fruit(4, "Cherries", "🍒", 600),
            new Fruit(5, "Kiwis", "🥝", 350),
            new Fruit(6, "Strawberries", "🍓", 500));

    // which stage, which server, which zone? The server tells us.
    @Value("${STAGE:laptop}") String stage;
    @Value("${SERVER:laptop}") String server;
    @Value("${ZONE:-}") String zone;
    @Value("${VERSION:0}") String version;

    final JdbcClient db;

    ShopController(JdbcClient db) {
        this.db = db;
    }

    @GetMapping("/api/fruits")
    List<Fruit> fruits() {
        return FRUITS;
    }

    // somebody buys: write it into the database
    @PostMapping("/api/buy/{id}")
    Map<String, Object> buy(@PathVariable int id) {
        Fruit fruit = FRUITS.get(id - 1);
        long order = db.sql("insert into orders (fruit, price) values (?, ?) returning id")
                .params(fruit.name(), fruit.price()).query(Long.class).single();
        return Map.of("bill", Bill.number(order), "fruit", fruit.name(), "price", fruit.price());
    }

    @GetMapping("/api/orders/count")
    long count() {
        return db.sql("select count(*) from orders").query(Long.class).single();
    }

    @GetMapping("/api/info")
    Map<String, String> info() {
        return Map.of("stage", stage, "server", server, "zone", zone, "version", version);
    }

    // the load balancer asks this every five seconds
    @GetMapping("/health")
    String health() {
        return "I am well";
    }
}
