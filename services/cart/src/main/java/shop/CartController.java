package shop;

import java.util.List;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class CartController {

    private final JdbcClient db;

    CartController(JdbcClient db) {
        this.db = db;
    }

    // which products are in the cart of this customer?
    @GetMapping("/cart/{customer}")
    List<Integer> show(@PathVariable String customer) {
        return db.sql("select product from cart where customer = ?")
                .param(customer).query(Integer.class).list();
    }

    @PostMapping("/cart/{customer}/{product}")
    void add(@PathVariable String customer, @PathVariable int product) {
        db.sql("insert into cart (customer, product) values (?, ?)")
                .param(customer).param(product).update();
    }

    @DeleteMapping("/cart/{customer}")
    void empty(@PathVariable String customer) {
        db.sql("delete from cart where customer = ?").param(customer).update();
    }
}
