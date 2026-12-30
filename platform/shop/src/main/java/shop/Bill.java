package shop;

class Bill {

    // every order gets a number for the bill, for example A-17
    // the first thousand orders get an A, then comes B, then C
    static String number(long order) {
        char letter = "ABC".charAt((int) (order / 1000));
        return letter + "-" + order;
    }
}
