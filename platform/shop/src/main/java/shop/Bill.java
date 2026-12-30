package shop;

class Bill {

    // every order gets a number for the bill, for example F-17
    static String number(long order) {
        return "F-" + order;
    }
}
