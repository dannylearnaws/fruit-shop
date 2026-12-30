package shop;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class PresentTest {

    @Test
    void everyOrderGetsAPresent() {
        for (long id = 1; id <= 100; id++) {
            assertThat(OrdersController.present(id)).isNotBlank();
        }
    }
}
