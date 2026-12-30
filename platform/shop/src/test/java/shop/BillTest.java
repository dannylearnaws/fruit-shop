package shop;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class BillTest {

    @Test
    void theBillHasANumber() {
        assertEquals("F-17", Bill.number(17));
    }
}
