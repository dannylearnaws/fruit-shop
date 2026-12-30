package shop;

import java.util.List;

public class Bill {

    // adds up the prices of everything that is in the cart
    static int total(List<Integer> cart, List<Product> products) {
        int sum = 0;
        for (int id : cart) {
            for (Product p : products) {
                if (p.id() == id) {
                    sum = sum + p.price();
                }
            }
        }
        return sum;
    }
}
