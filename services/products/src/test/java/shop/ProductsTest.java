package shop;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class ProductsTest {

    @Test
    void everyProductHasAPrice() {
        assertThat(ProductsController.PRODUCTS).isNotEmpty();
        assertThat(ProductsController.PRODUCTS).allMatch(p -> p.price() > 0);
    }
}
