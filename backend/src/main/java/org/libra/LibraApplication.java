package org.libra;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@SpringBootApplication
public class LibraApplication {
    public static void main(String[] args) { SpringApplication.run(LibraApplication.class, args); }

    @Bean BCryptPasswordEncoder passwords() { return new BCryptPasswordEncoder(12); }

    @Bean WebMvcConfigurer localFlutterWeb(@Value("${libra.web-origin}") String origin) {
        return new WebMvcConfigurer() {
            @Override public void addCorsMappings(CorsRegistry registry) {
                if (!origin.isBlank()) registry.addMapping("/api/**").allowedOrigins(origin)
                        .allowedMethods("GET","POST","PUT","DELETE","OPTIONS")
                        .allowedHeaders("Authorization","Content-Type");
            }
        };
    }

    @Bean CommandLineRunner localAccounts(JdbcTemplate db, BCryptPasswordEncoder passwords,
            @Value("${libra.student-password}") String student, @Value("${libra.librarian-password}") String librarian) {
        return args -> {
            seed(db,passwords,"Libra Student","student@example.com",student,"STUDENT");
            seed(db,passwords,"Libra Librarian","librarian@example.com",librarian,"LIBRARIAN");
        };
    }
    private void seed(JdbcTemplate db, BCryptPasswordEncoder encoder, String name, String email, String password, String role) {
        if (password.isBlank()) return;
        if (password.length()<10 || password.getBytes(StandardCharsets.UTF_8).length>72)
            throw new IllegalArgumentException("Local account passwords must be at least 10 characters and at most 72 UTF-8 bytes.");
        db.update("INSERT IGNORE INTO accounts(name,email,password_hash,role) VALUES (?,?,?,?)",name,email,encoder.encode(password),role);
    }
}

@RestControllerAdvice
class LibraErrors {
    @ExceptionHandler(ResponseStatusException.class)
    ResponseEntity<Map<String,Object>> expected(ResponseStatusException error) {
        return ResponseEntity.status(error.getStatusCode()).body(Map.of("status",error.getStatusCode().value(),
                "message",Objects.toString(error.getReason(),"Request failed.")));
    }
}

@RestController
@RequestMapping("/api")
class LibraController {
    private static final SecureRandom RANDOM=new SecureRandom();
    private static final String AUTH="Authorization";
    private static final String BOOK_COLUMNS="b.id,b.title,b.author,b.category,b.description,b.isbn,b.publisher,b.location,b.cover_color AS coverColor,b.total_copies AS totalCopies,b.available_copies AS availableCopies";
    private static final String LOAN_COLUMNS="SELECT l.id,l.book_id AS bookId,b.title,b.author,b.cover_color AS coverColor,l.due_date AS dueDate,l.status,l.duration_days AS durationDays,l.note,b.location,a.name AS studentName,l.created_at AS createdAt,"
            +"CASE WHEN l.status IN ('BORROWED','RETURN_REQUESTED') THEN GREATEST(DATEDIFF(CURRENT_DATE,l.due_date),0) ELSE 0 END AS lateDays"
            +" FROM loans l JOIN books b ON b.id=l.book_id JOIN accounts a ON a.id=l.account_id";
    private static final String REVIEW_COLUMNS="SELECT r.id,r.book_id AS bookId,b.title AS bookTitle,r.title,r.comment,r.rating,r.spoiler,a.name AS author,r.created_at AS createdAt FROM reviews r JOIN accounts a ON a.id=r.account_id JOIN books b ON b.id=r.book_id";
    private static final String EVENT_COLUMNS="e.id,e.title,e.description,e.event_date AS eventDate,e.location";
    private static final String SUPPORT_TICKETS="SELECT t.id,a.name AS author,t.subject,t.message,t.created_at AS createdAt,t.status"
            +" FROM support_tickets t JOIN accounts a ON a.id=t.account_id";
    private final JdbcTemplate db;
    private final BCryptPasswordEncoder passwords;
    private final String dummyHash;

    LibraController(JdbcTemplate db, BCryptPasswordEncoder passwords) {
        this.db=db; this.passwords=passwords; dummyHash=passwords.encode("dummy-account-check");
    }

    @GetMapping("/health") public Map<String,String> health() {
        db.queryForObject("SELECT 1",Integer.class); return Map.of("status","ok");
    }

    @PostMapping("/auth/register") @Transactional
    public Map<String,Object> register(@RequestBody Map<String,Object> input) {
        String email=email(input);
        if (Set.of("student@example.com","librarian@example.com").contains(email)) throw conflict("That email is reserved.");
        try {
            db.update("INSERT INTO accounts(name,email,password_hash,role) VALUES (?,?,?,'STUDENT')",
                    required(input,"name",100),email,passwords.encode(newPassword(input,"password")));
        } catch (DuplicateKeyException e) { throw conflict("That email is already registered."); }
        return session(one("SELECT * FROM accounts WHERE email=?","Account not found.",email));
    }

    @PostMapping("/auth/login") @Transactional
    public Map<String,Object> login(@RequestBody Map<String,Object> input) {
        var found=db.queryForList("SELECT * FROM accounts WHERE email=?",email(input));
        var account=found.isEmpty()?null:found.get(0);
        if (!passwords.matches(password(input,"password"),account==null?dummyHash:(String)account.get("password_hash")) || account==null)
            throw error(HttpStatus.UNAUTHORIZED,"Incorrect email or password.");
        db.update("DELETE FROM sessions WHERE account_id=? AND expires_at<=CURRENT_TIMESTAMP",account.get("id"));
        return session(account);
    }

    @PostMapping("/auth/logout")
    public Map<String,Object> logout(@RequestHeader(value=AUTH,required=false) String auth) {
        db.update("DELETE FROM sessions WHERE token_hash=?",digest(token(auth))); return ok();
    }

    @PostMapping({"/auth/forgot-password","/auth/reset-password"})
    public Map<String,Object> recovery() { throw error(HttpStatus.NOT_IMPLEMENTED,"Email recovery is not configured. Contact the library."); }

    @PostMapping("/auth/change-password") @Transactional
    public Map<String,Object> changePassword(@RequestHeader(value=AUTH,required=false) String auth,@RequestBody Map<String,Object> input) {
        Object id=user(auth).get("id");
        var account=one("SELECT password_hash FROM accounts WHERE id=? FOR UPDATE","Account not found.",id);
        if (!passwords.matches(password(input,"oldPassword"),(String)account.get("password_hash")))
            throw bad("Current password is incorrect.");
        db.update("UPDATE accounts SET password_hash=? WHERE id=?",passwords.encode(newPassword(input,"newPassword")),id);
        db.update("DELETE FROM sessions WHERE account_id=? AND token_hash<>?",id,digest(token(auth))); return ok();
    }

    @GetMapping("/me")
    public Map<String,Object> profileRoute(@RequestHeader(value=AUTH,required=false) String auth) { return profile(user(auth)); }

    @GetMapping("/profile")
    public Map<String,Object> profileWithPhoto(@RequestHeader(value=AUTH,required=false) String auth) {
        return ownProfile(user(auth));
    }

    @PutMapping("/profile") @Transactional(isolation=Isolation.READ_COMMITTED)
    public Map<String,Object> profileUpdate(@RequestHeader(value=AUTH,required=false) String auth,@RequestBody Map<String,Object> input) {
        var account=user(auth); Object id=account.get("id");
        boolean updatePhoto=input.containsKey("photoData");
        ProfilePhoto photo=updatePhoto && input.get("photoData")!=null?ProfilePhoto.parse(input.get("photoData")):null;
        String name=input.containsKey("name")?required(input,"name",100):Objects.toString(account.get("name"),"");
        String phone=optional(input,"phone",40,Objects.toString(account.get("phone"),""));
        String gender=optional(input,"gender",32,Objects.toString(account.get("gender"),""));
        Object date=account.get("dateOfBirth");
        if (input.containsKey("dateOfBirth")) {
            String value=input.get("dateOfBirth")==null?"":optional(input,"dateOfBirth",10,"");
            try { date=value.isEmpty()?null:LocalDate.parse(value); }
            catch (java.time.format.DateTimeParseException e) { throw bad("Date of birth must use YYYY-MM-DD."); }
            if (date instanceof LocalDate parsed && (parsed.isAfter(LocalDate.now(ZoneOffset.UTC)) || parsed.getYear()<1900))
                throw bad("Enter a valid date of birth.");
        }
        db.update("UPDATE accounts SET name=?,phone=?,birth_date=?,gender=? WHERE id=?",name,phone,date,gender,id);
        if (updatePhoto) {
            if (photo==null) db.update("DELETE FROM profile_photos WHERE account_id=?",id);
            else db.update("INSERT INTO profile_photos(account_id,media_type,image_bytes) VALUES (?,?,?) "
                    +"ON DUPLICATE KEY UPDATE media_type=?,image_bytes=?",
                    id,photo.mediaType(),photo.bytes(),photo.mediaType(),photo.bytes());
        }
        return ownProfile(user(auth));
    }

    private Map<String,Object> ownProfile(Map<String,Object> account) {
        var result=profile(account);
        var rows=db.query("SELECT media_type,image_bytes FROM profile_photos WHERE account_id=?",
                (rs,index)->new ProfilePhoto(rs.getString(1),rs.getBytes(2)),account.get("id"));
        result.put("photoData",rows.isEmpty()?null:rows.get(0).dataUri());
        return result;
    }

    @GetMapping("/books")
    public List<Map<String,Object>> books(@RequestHeader(value=AUTH,required=false) String auth,
            @RequestParam(defaultValue="") String q,@RequestParam(defaultValue="") String category) {
        user(auth); q=bounded(q,160,"Search"); category=bounded(category,80,"Category");
        String like="%"+q.toLowerCase(Locale.ROOT).replace("!","!!").replace("%","!%").replace("_","!_")+"%";
        return db.queryForList("SELECT "+BOOK_COLUMNS+" FROM books b WHERE b.archived=FALSE AND (LOWER(b.title) LIKE ? ESCAPE '!' "
                +"OR LOWER(b.author) LIKE ? ESCAPE '!' OR b.isbn LIKE ? ESCAPE '!') AND (?='' OR LOWER(b.category)=LOWER(?)) ORDER BY b.title LIMIT 200",
                like,like,like,category,category);
    }

    @GetMapping("/books/{id}")
    public Map<String,Object> book(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        user(auth); return findBook(id,false);
    }

    @PostMapping("/books") @Transactional
    public Map<String,Object> add(@RequestHeader(value=AUTH,required=false) String auth,@RequestBody Map<String,Object> input) {
        librarian(auth); Book b=bookInput(input);
        try {
            db.update("INSERT INTO books(title,author,category,description,isbn,publisher,location,cover_color,total_copies,available_copies) VALUES (?,?,?,?,?,?,?,?,?,?)",
                    b.title,b.author,b.category,b.description,b.isbn,b.publisher,b.location,b.coverColor,b.totalCopies,b.totalCopies);
        } catch (DuplicateKeyException e) { throw conflict("This ISBN is already in the catalog."); }
        return one("SELECT "+BOOK_COLUMNS+" FROM books b WHERE b.isbn=?","Book not found.",b.isbn);
    }

    @PutMapping("/books/{id}") @Transactional
    public Map<String,Object> update(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id,@RequestBody Map<String,Object> input) {
        librarian(auth); var current=findBook(id,true); Book b=bookInput(input);
        int checkedOut=number(current.get("totalCopies"))-number(current.get("availableCopies"));
        if (b.totalCopies<checkedOut) throw conflict("Total copies cannot be below the number checked out.");
        try {
            db.update("UPDATE books SET title=?,author=?,category=?,description=?,isbn=?,publisher=?,location=?,cover_color=?,total_copies=?,available_copies=? WHERE id=?",
                    b.title,b.author,b.category,b.description,b.isbn,b.publisher,b.location,b.coverColor,b.totalCopies,b.totalCopies-checkedOut,id);
        } catch (DuplicateKeyException e) { throw conflict("This ISBN is already in the catalog."); }
        return findBook(id,false);
    }

    @DeleteMapping("/books/{id}") @Transactional
    public Map<String,Object> archive(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        librarian(auth); findBook(id,true);
        if (!db.queryForList("SELECT id FROM loans WHERE book_id=? AND status IN ('PENDING','RESERVED','READY','BORROWED','RETURN_REQUESTED') LIMIT 1 FOR UPDATE",id).isEmpty())
            throw conflict("Close open requests and loans before archiving this book.");
        db.update("UPDATE books SET archived=TRUE WHERE id=?",id); return ok();
    }

    @GetMapping("/saved-books")
    public List<Map<String,Object>> savedBooks(@RequestHeader(value=AUTH,required=false) String auth) {
        return db.queryForList("SELECT "+BOOK_COLUMNS+" FROM saved_books s JOIN books b ON b.id=s.book_id "
                +"WHERE s.account_id=? AND b.archived=FALSE ORDER BY s.created_at DESC,b.title",student(auth).get("id"));
    }
    @PostMapping("/saved-books/{id}") @Transactional
    public Map<String,Object> saveBook(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        Object account=student(auth).get("id"); findBook(id,false);
        db.update("INSERT IGNORE INTO saved_books(account_id,book_id) VALUES (?,?)",account,id); return ok();
    }
    @DeleteMapping("/saved-books/{id}")
    public Map<String,Object> unsaveBook(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        db.update("DELETE FROM saved_books WHERE account_id=? AND book_id=?",student(auth).get("id"),id); return ok();
    }

    @PostMapping("/books/{id}/borrow") @Transactional(isolation=Isolation.READ_COMMITTED)
    public Map<String,Object> borrow(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id,
            @RequestBody(required=false) Map<String,Object> input) { return requestBook(student(auth),id,false,input==null?Map.of():input); }
    @PostMapping("/books/{id}/reserve") @Transactional(isolation=Isolation.READ_COMMITTED)
    public Map<String,Object> reserve(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        return requestBook(student(auth),id,true,Map.of());
    }

    private Map<String,Object> requestBook(Map<String,Object> student,long id,boolean reserve,Map<String,Object> input) {
        var book=findBook(id,true); var member=student.get("id");
        one("SELECT id FROM accounts WHERE id=? FOR UPDATE","Account not found.",member);
        if (!reserve && number(book.get("availableCopies"))==0) throw conflict("No copies available. Reserve this book instead.");
        var open=db.queryForList("SELECT book_id FROM loans WHERE account_id=? AND status IN ('PENDING','RESERVED','READY','BORROWED','RETURN_REQUESTED')",member);
        if (open.stream().anyMatch(row->numberLong(row.get("book_id"))==id)) throw conflict("You already have an open request or loan for this book.");
        if (open.size()>=3) throw conflict("You can have up to 3 active loans and pending requests.");
        int days=input.containsKey("durationDays")?integer(input,"durationDays",1,30):7;
        db.update("INSERT INTO loans(account_id,book_id,status,duration_days,note) VALUES (?,?,?,?,?)",member,id,reserve?"RESERVED":"PENDING",days,
                optional(input,"note",500,""));
        var result=one(LOAN_COLUMNS+" WHERE l.book_id=? AND l.account_id=? ORDER BY l.id DESC LIMIT 1","Request not found.",id,member);
        notify(numberLong(member),reserve?"Reservation received":"Borrow request submitted","Your request for "+book.get("title")+" is awaiting the library.");
        return result;
    }

    @GetMapping("/loans")
    public List<Map<String,Object>> loans(@RequestHeader(value=AUTH,required=false) String auth) {
        var account=user(auth);
        return "LIBRARIAN".equals(account.get("role"))?allLoans(""):db.queryForList(LOAN_COLUMNS+" WHERE l.account_id=? ORDER BY l.id DESC",account.get("id"));
    }
    @GetMapping("/staff/loans")
    public List<Map<String,Object>> staffLoans(@RequestHeader(value=AUTH,required=false) String auth,@RequestParam(defaultValue="") String status) {
        librarian(auth); return allLoans(bounded(status,24,"Status").toUpperCase(Locale.ROOT));
    }
    @GetMapping("/staff/summary")
    public Map<String,Object> summary(@RequestHeader(value=AUTH,required=false) String auth) {
        librarian(auth);
        return one("SELECT (SELECT COUNT(*) FROM books WHERE archived=FALSE) AS totalBooks,"
                +"(SELECT COUNT(*) FROM accounts WHERE role='STUDENT') AS members,"
                +"(SELECT COUNT(*) FROM loans WHERE status IN ('BORROWED','RETURN_REQUESTED') AND due_date<CURRENT_DATE) AS overdue,"
                +"(SELECT COUNT(*) FROM loans WHERE status IN ('PENDING','RESERVED','READY')) AS pending,"
                +"(SELECT COUNT(*) FROM loans WHERE checkout_date=CURRENT_DATE) AS checkoutsToday,"
                +"(SELECT COUNT(*) FROM loans WHERE return_date=CURRENT_DATE) AS returnsToday,"
                +"(SELECT COUNT(*) FROM support_tickets WHERE status='OPEN') AS openSupportTickets","Summary not found.");
    }
    @PostMapping("/loans/{id}/ready") @Transactional
    public Map<String,Object> ready(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        librarian(auth); var row=lockLoanAndBook(id); status(row,"RESERVED");
        var book=findBook(numberLong(row.get("book_id")),true);
        if (number(book.get("availableCopies"))==0) throw conflict("No copies are available for pickup yet.");
        db.update("UPDATE loans SET status='READY' WHERE id=?",id);
        notify(numberLong(row.get("account_id")),"Reservation ready","Your reservation is ready for pickup at "+book.get("location")+".");
        return loan(id);
    }
    @PostMapping("/loans/{id}/approve") @Transactional
    public Map<String,Object> approve(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        librarian(auth); var row=lockLoanAndBook(id); status(row,"PENDING","RESERVED","READY");
        if (db.update("UPDATE books SET available_copies=available_copies-1 WHERE id=? AND available_copies>0",row.get("book_id"))==0)
            throw conflict("No available copies. This request has not been approved.");
        LocalDate due=LocalDate.now(ZoneOffset.UTC).plusDays(number(row.get("duration_days")));
        db.update("UPDATE loans SET status='BORROWED',due_date=?,checkout_date=CURRENT_DATE WHERE id=?",due,id);
        notify(numberLong(row.get("account_id")),"Request approved","Your book is due "+due+"."); return loan(id);
    }
    @PostMapping("/loans/{id}/decline") @Transactional
    public Map<String,Object> decline(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        librarian(auth); var row=lockLoanAndBook(id); status(row,"PENDING","RESERVED","READY");
        db.update("UPDATE loans SET status='DECLINED' WHERE id=?",id);
        notify(numberLong(row.get("account_id")),"Request declined","The library declined your request."); return loan(id);
    }
    @PostMapping("/loans/{id}/cancel") @Transactional
    public Map<String,Object> cancel(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        var row=ownedLoan(student(auth),id); status(row,"PENDING","RESERVED","READY");
        db.update("UPDATE loans SET status='CANCELED' WHERE id=?",id); return loan(id);
    }
    @PostMapping("/loans/{id}/return") @Transactional
    public Map<String,Object> returnRequest(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        var row=ownedLoan(student(auth),id); status(row,"BORROWED");
        db.update("UPDATE loans SET status='RETURN_REQUESTED' WHERE id=?",id);
        notify(numberLong(row.get("account_id")),"Return requested","Bring the book back to the library for confirmation."); return loan(id);
    }
    @PostMapping("/loans/{id}/complete") @Transactional
    public Map<String,Object> complete(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        librarian(auth); var row=lockLoanAndBook(id); status(row,"RETURN_REQUESTED");
        db.update("UPDATE books SET available_copies=available_copies+1 WHERE id=?",row.get("book_id"));
        db.update("UPDATE loans SET status='RETURNED',return_date=CURRENT_DATE WHERE id=?",id);
        notify(numberLong(row.get("account_id")),"Return confirmed","The library has checked in your book."); return loan(id);
    }

    @GetMapping("/events")
    public List<Map<String,Object>> events(@RequestHeader(value=AUTH,required=false) String auth) {
        user(auth); return db.queryForList("SELECT "+EVENT_COLUMNS+" FROM events e ORDER BY e.event_date");
    }
    @GetMapping("/events/{id}")
    public Map<String,Object> event(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        var account=user(auth);
        return one("SELECT "+EVENT_COLUMNS+", EXISTS(SELECT 1 FROM event_registrations r WHERE r.account_id=? AND r.event_id=e.id) AS registered FROM events e WHERE e.id=?",
                "Event not found.",account.get("id"),id);
    }
    @GetMapping("/events/registrations")
    public List<Map<String,Object>> eventRegistrations(@RequestHeader(value=AUTH,required=false) String auth) {
        return db.queryForList("SELECT "+EVENT_COLUMNS+", TRUE AS registered FROM event_registrations r JOIN events e ON e.id=r.event_id "
                +"WHERE r.account_id=? ORDER BY e.event_date",student(auth).get("id"));
    }
    @PostMapping("/events/{id}/register") @Transactional
    public Map<String,Object> registerEvent(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        var who=student(auth);
        if (db.queryForList("SELECT id FROM events WHERE id=? AND event_date>=CURRENT_DATE",id).isEmpty())
            throw missing("This event is not open for registration.");
        if (db.update("INSERT IGNORE INTO event_registrations(account_id,event_id) VALUES (?,?)",who.get("id"),id)>0)
            notify(numberLong(who.get("id")),"Event registration confirmed","Your spot is saved in My Events.");
        return event(auth,id);
    }
    @PostMapping("/events/{id}/cancel")
    public Map<String,Object> cancelEvent(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        db.update("DELETE FROM event_registrations WHERE account_id=? AND event_id=?",student(auth).get("id"),id); return ok();
    }

    @GetMapping("/books/{id}/reviews")
    public List<Map<String,Object>> reviews(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        user(auth); findBook(id,false);
        return db.queryForList(REVIEW_COLUMNS+" WHERE r.book_id=? ORDER BY r.created_at DESC LIMIT 100",id);
    }
    @PostMapping("/books/{id}/reviews") @Transactional
    public List<Map<String,Object>> addReview(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id,@RequestBody Map<String,Object> input) {
        var student=student(auth); findBook(id,true);
        try {
            db.update("INSERT INTO reviews(account_id,book_id,title,rating,comment,spoiler) VALUES (?,?,?,?,?,?)",
                    student.get("id"),id,optional(input,"title",150,""),integer(input,"rating",1,5),required(input,"comment",1000),bool(input,"spoiler",false));
        } catch (DuplicateKeyException e) { throw conflict("You already reviewed this book."); }
        return reviews(auth,id);
    }
    @GetMapping("/reviews/mine")
    public List<Map<String,Object>> myReviews(@RequestHeader(value=AUTH,required=false) String auth) {
        return db.queryForList(REVIEW_COLUMNS+" WHERE r.account_id=? ORDER BY r.created_at DESC LIMIT 100",student(auth).get("id"));
    }
    @PutMapping("/reviews/{id}") @Transactional
    public Map<String,Object> editReview(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id,@RequestBody Map<String,Object> input) {
        Object account=student(auth).get("id");
        var old=one(REVIEW_COLUMNS+" WHERE r.id=? AND r.account_id=?","Review not found.",id,account);
        db.update("UPDATE reviews SET title=?,rating=?,comment=?,spoiler=? WHERE id=? AND account_id=?",
                optional(input,"title",150,Objects.toString(old.get("title"),"")),
                input.containsKey("rating")?integer(input,"rating",1,5):number(old.get("rating")),
                input.containsKey("comment")?required(input,"comment",1000):old.get("comment"),
                bool(input,"spoiler",Boolean.TRUE.equals(old.get("spoiler"))),id,account);
        return one(REVIEW_COLUMNS+" WHERE r.id=? AND r.account_id=?","Review not found.",id,account);
    }
    @DeleteMapping("/reviews/{id}")
    public Map<String,Object> deleteReview(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        if (db.update("DELETE FROM reviews WHERE id=? AND account_id=?",id,student(auth).get("id"))==0) throw missing("Review not found.");
        return ok();
    }

    @PostMapping("/support/tickets") @Transactional
    public Map<String,Object> support(@RequestHeader(value=AUTH,required=false) String auth,@RequestBody Map<String,Object> input) {
        Object account=user(auth).get("id");
        var key=new org.springframework.jdbc.support.GeneratedKeyHolder();
        String subject=required(input,"subject",130), message=required(input,"message",3000);
        db.update(connection->{
            var stmt=connection.prepareStatement("INSERT INTO support_tickets(account_id,subject,message) VALUES (?,?,?)",java.sql.Statement.RETURN_GENERATED_KEYS);
            stmt.setObject(1,account); stmt.setString(2,subject); stmt.setString(3,message); return stmt;
        },key);
        return Map.of("ok",true,"id",Objects.requireNonNull(key.getKey()).longValue(),"status","OPEN");
    }
    @GetMapping("/staff/support-tickets")
    public List<Map<String,Object>> staffSupportTickets(@RequestHeader(value=AUTH,required=false) String auth,
            @RequestParam(defaultValue="") String status) {
        librarian(auth);
        String filter=bounded(status,20,"Status").toUpperCase(Locale.ROOT);
        if (filter.isEmpty() || "ALL".equals(filter))
            return db.queryForList(SUPPORT_TICKETS+" ORDER BY t.created_at DESC,t.id DESC LIMIT 250");
        return db.queryForList(SUPPORT_TICKETS+" WHERE t.status=? ORDER BY t.created_at DESC,t.id DESC LIMIT 250",ticketStatus(filter));
    }

    @PostMapping("/staff/support-tickets/{id}/status") @Transactional
    public Map<String,Object> staffSupportStatus(@RequestHeader(value=AUTH,required=false) String auth,
            @PathVariable long id,@RequestBody Map<String,Object> input) {
        librarian(auth);
        String next=ticketStatus(required(input,"status",20).toUpperCase(Locale.ROOT));
        one("SELECT id FROM support_tickets WHERE id=? FOR UPDATE","Support ticket not found.",id);
        db.update("UPDATE support_tickets SET status=? WHERE id=?",next,id);
        return one(SUPPORT_TICKETS+" WHERE t.id=?","Support ticket not found.",id);
    }

    private String ticketStatus(String value) {
        if (!Set.of("OPEN","RESOLVED").contains(value)) throw bad("Status must be OPEN or RESOLVED.");
        return value;
    }

    @GetMapping("/notifications")
    public List<Map<String,Object>> notifications(@RequestHeader(value=AUTH,required=false) String auth) {
        return db.queryForList("SELECT id,title,message,created_at AS createdAt,is_read AS `read` FROM notifications WHERE account_id=? ORDER BY id DESC LIMIT 100",
                user(auth).get("id"));
    }
    @PostMapping("/notifications/{id}/read")
    public Map<String,Object> readNotification(@RequestHeader(value=AUTH,required=false) String auth,@PathVariable long id) {
        Object account=user(auth).get("id");
        one("SELECT id FROM notifications WHERE id=? AND account_id=?","Notification not found.",id,account);
        db.update("UPDATE notifications SET is_read=TRUE WHERE id=? AND account_id=?",id,account); return ok();
    }
    @PostMapping("/notifications/read-all")
    public Map<String,Object> markAllRead(@RequestHeader(value=AUTH,required=false) String auth) {
        return Map.of("ok",true,"updated",db.update("UPDATE notifications SET is_read=TRUE WHERE account_id=? AND is_read=FALSE",user(auth).get("id")));
    }

    private void notify(long account,String title,String message) {
        db.update("INSERT INTO notifications(account_id,title,message) VALUES (?,?,?)",account,title,message);
    }
    private Map<String,Object> findBook(long id,boolean lock) {
        return one("SELECT "+BOOK_COLUMNS+" FROM books b WHERE b.id=? AND b.archived=FALSE"+(lock?" FOR UPDATE":""),"Book not found.",id);
    }
    private Map<String,Object> loan(long id) { return one(LOAN_COLUMNS+" WHERE l.id=?","Loan not found.",id); }
    private List<Map<String,Object>> allLoans(String status) {
        return db.queryForList(LOAN_COLUMNS+" WHERE (?='' OR l.status=?) ORDER BY l.id DESC LIMIT 250",status,status);
    }
    private Map<String,Object> lockLoanAndBook(long id) {
        var lookup=one("SELECT book_id FROM loans WHERE id=?","Loan not found.",id);
        findBook(numberLong(lookup.get("book_id")),true);
        return one("SELECT * FROM loans WHERE id=? FOR UPDATE","Loan not found.",id);
    }
    private Map<String,Object> ownedLoan(Map<String,Object> who,long id) {
        one("SELECT id FROM loans WHERE id=? AND account_id=?","Loan not found.",id,who.get("id"));
        return lockLoanAndBook(id);
    }
    private void status(Map<String,Object> row,String... expected) {
        for (String value:expected) if (value.equals(row.get("status"))) return;
        throw conflict("The loan cannot be changed from its current status.");
    }
    private Map<String,Object> one(String sql,String msg,Object... args) {
        var rows=db.queryForList(sql,args); if (rows.isEmpty()) throw missing(msg); return rows.get(0);
    }
    private Map<String,Object> profile(Map<String,Object> a) {
        LinkedHashMap<String,Object> p=new LinkedHashMap<>();
        p.put("id",a.get("id")); p.put("memberId",String.format(Locale.ROOT,"LIB-%05d",numberLong(a.get("id"))));
        p.put("name",a.get("name")); p.put("email",a.get("email")); p.put("role",a.get("role"));
        p.put("phone",Objects.toString(a.get("phone"),"")); p.put("gender",Objects.toString(a.get("gender"),""));
        p.put("dateOfBirth",Objects.toString(a.getOrDefault("dateOfBirth",a.get("birth_date")),null)); return p;
    }
    private Map<String,Object> session(Map<String,Object> a) {
        byte[] bytes=new byte[32]; RANDOM.nextBytes(bytes);
        String token=Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        db.update("INSERT INTO sessions(token_hash,account_id,expires_at) VALUES (?,?,?)",digest(token),a.get("id"),
                Timestamp.from(Instant.now().plus(12,ChronoUnit.HOURS)));
        var result=new LinkedHashMap<>(profile(a)); result.put("token",token); return result;
    }
    private Map<String,Object> user(String auth) {
        var rows=db.queryForList("SELECT a.id,a.name,a.email,a.role,a.phone,a.gender,a.birth_date AS dateOfBirth FROM sessions s JOIN accounts a ON a.id=s.account_id "
                +"WHERE s.token_hash=? AND s.expires_at>CURRENT_TIMESTAMP",digest(token(auth)));
        if (rows.isEmpty()) throw error(HttpStatus.UNAUTHORIZED,"Session expired. Sign in again."); return rows.get(0);
    }
    private Map<String,Object> role(String auth,String expected) {
        var who=user(auth);
        if (!expected.equals(who.get("role"))) throw error(HttpStatus.FORBIDDEN,"This action requires a "+expected.toLowerCase(Locale.ROOT)+" account.");
        return who;
    }
    private Map<String,Object> librarian(String auth) { return role(auth,"LIBRARIAN"); }
    private Map<String,Object> student(String auth) { return role(auth,"STUDENT"); }
    private String token(String auth) {
        if (auth==null || !auth.matches("Bearer [A-Za-z0-9_-]{43}")) throw error(HttpStatus.UNAUTHORIZED,"Sign in to continue.");
        return auth.substring(7);
    }
    private String digest(String value) {
        try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8))); }
        catch (NoSuchAlgorithmException e) { throw new IllegalStateException(e); }
    }
    private String email(Map<String,Object> input) {
        String value=required(input,"email",254).toLowerCase(Locale.ROOT);
        if (!value.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+")) throw bad("Enter a valid email address."); return value;
    }
    private String password(Map<String,Object> input,String key) {
        if (!(input.get(key) instanceof String value) || value.isBlank() || value.getBytes(StandardCharsets.UTF_8).length>72)
            throw bad("Enter a password of at most 72 UTF-8 bytes."); return value;
    }
    private String newPassword(Map<String,Object> input,String key) {
        String value=password(input,key); if (value.length()<10) throw bad("Password must contain at least 10 characters."); return value;
    }
    private String bounded(String value,int max,String key) {
        if (value.length()>max) throw bad(key+" must be at most "+max+" characters."); return value.strip();
    }
    private String required(Map<String,Object> input,String key,int max) {
        String value=optional(input,key,max,""); if (value.isEmpty()) throw bad(key+" is required."); return value;
    }
    private String optional(Map<String,Object> input,String key,int max,String fallback) {
        if (!input.containsKey(key)) return fallback;
        if (!(input.get(key) instanceof String value)) throw bad(key+" must be text."); return bounded(value,max,key);
    }
    private int integer(Map<String,Object> input,String key,int min,int max) {
        if (!(input.get(key) instanceof Number value) || value.intValue()!=value.doubleValue() || value.intValue()<min || value.intValue()>max)
            throw bad(key+" must be a whole number between "+min+" and "+max+"."); return value.intValue();
    }
    private boolean bool(Map<String,Object> input,String key,boolean fallback) {
        if (!input.containsKey(key)) return fallback;
        if (!(input.get(key) instanceof Boolean value)) throw bad(key+" must be true or false."); return value;
    }
    private int number(Object value) { return ((Number)value).intValue(); }
    private long numberLong(Object value) { return ((Number)value).longValue(); }
    private record Book(String title,String author,String category,String description,String isbn,String publisher,String location,String coverColor,int totalCopies) {}
    private Book bookInput(Map<String,Object> input) {
        String color=optional(input,"coverColor",7,"#577775");
        if (!color.matches("#[0-9A-Fa-f]{6}")) throw bad("coverColor must be a hex color such as #577775.");
        return new Book(required(input,"title",160),required(input,"author",120),required(input,"category",80),optional(input,"description",2000,""),
                required(input,"isbn",32),optional(input,"publisher",120,""),optional(input,"location",120,"Main library · Counter 1"),color,
                integer(input,"totalCopies",0,10000));
    }
    private Map<String,Object> ok() { return Map.of("ok",true); }
    private ResponseStatusException error(HttpStatus code,String message) { return new ResponseStatusException(code,message); }
    private ResponseStatusException missing(String msg) { return error(HttpStatus.NOT_FOUND,msg); }
    private ResponseStatusException bad(String msg) { return error(HttpStatus.BAD_REQUEST,msg); }
    private ResponseStatusException conflict(String msg) { return error(HttpStatus.CONFLICT,msg); }
}

