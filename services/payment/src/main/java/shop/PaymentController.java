package shop;

import java.util.UUID;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class PaymentController {

    public record Receipt(String number, int amount) {}

    // This is a play bank. It says yes to everything.
    @PostMapping("/pay/{amount}")
    Receipt pay(@PathVariable int amount) {
        return new Receipt(UUID.randomUUID().toString().substring(0, 8), amount);
    }
}
