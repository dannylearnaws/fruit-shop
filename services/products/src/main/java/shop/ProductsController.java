package shop;

import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ProductsController {

    // the price is in cents
    static final List<Product> PRODUCTS = List.of(
            new Product(1, "Apples", "🍎", 300),
            new Product(2, "Pears", "🍐", 400),
            new Product(3, "Bananas", "🍌", 200),
            new Product(4, "Cherries", "🍒", 600),
            new Product(5, "Kiwis", "🥝", 350),
            new Product(6, "Grapes", "🍇", 500),
            new Product(7, "Strawberries", "🍓", 450));

    @GetMapping("/products")
    List<Product> all() {
        return PRODUCTS;
    }
}
