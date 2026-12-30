package shop;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class BillTest {

    @Test
    void theBillHasANumber() {
        assertEquals("A-17", Bill.number(17));
    }

    // this one broke production
    @Test
    void itAlsoWorksWithManyOrders() {
        assertEquals("D-3000", Bill.number(3000));
        assertEquals("A-26000", Bill.number(26000));
        assertEquals("M-1000000", Bill.number(1_000_000));
    }
}
