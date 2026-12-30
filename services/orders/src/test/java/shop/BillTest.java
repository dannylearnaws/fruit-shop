package shop;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;

class BillTest {

    List<Product> products = List.of(
            new Product(1, "Apples", "🍎", 300),
            new Product(2, "Pears", "🍐", 400));

    @Test
    void twoApplesAndOnePear() {
        assertThat(Bill.total(List.of(1, 1, 2), products)).isEqualTo(1000);
    }

    @Test
    void anEmptyCartCostsNothing() {
        assertThat(Bill.total(List.of(), products)).isZero();
    }
}
