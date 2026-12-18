"""Exercise the REST API with disposable records, using the configured librarian."""
import json
import base64
import struct
import zlib
import os
import uuid
from urllib.error import HTTPError
from urllib.request import Request, urlopen

base = os.getenv('LIBRA_API_URL', 'http://127.0.0.1:8080/api').rstrip('/')
password = 'Student-test-' + uuid.uuid4().hex[:12]
email = 'smoke-' + uuid.uuid4().hex[:12] + '@example.com'


def call(path, method='GET', body=None, token=None, expected=200):
    headers = {'Accept': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    data = None if body is None else json.dumps(body).encode()
    if data is not None:
        headers['Content-Type'] = 'application/json'
    req = Request(base + path, headers=headers, method=method, data=data)
    try:
        response = urlopen(req, timeout=15)
    except HTTPError as exc:
        response = exc
    with response:
        result = json.load(response)
        assert response.code == expected, (path, expected, response.code, result)
        return result


assert call('/health') == {'status': 'ok'}
call('/books', expected=401)
s = call('/auth/register','POST',{'name':'Libra Test','email':email,'password':password})['token']
other_session = call('/auth/login','POST',{'email':email,'password':password})['token']
call('/staff/loans',token=s,expected=403)
a = call('/auth/login','POST',{'email':os.getenv('LIBRA_TEST_LIBRARIAN_EMAIL','librarian@example.com'),
                             'password':os.environ['LIBRA_LIBRARIAN_PASSWORD']})['token']
assert 'pending' in call('/staff/summary',token=a)
profile = call('/profile','PUT',{'name':'Profile Test','phone':'012345678','dateOfBirth':'2000-02-29','gender':'Other'},s)
assert profile['phone'] == '012345678' and profile['dateOfBirth'] == '2000-02-29' and profile['memberId'].startswith('LIB-')
# Profile photos are private, type/dimension checked and independently replaceable.
def sample_png(width=2, rgb=(180, 25, 90)):
    def chunk(tag, data):
        raw=tag+data
        return struct.pack('!I',len(data))+raw+struct.pack('!I',zlib.crc32(raw))
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('!IIBBBBB',width,2,8,2,0,0,0))
            +chunk(b'IDAT',zlib.compress((b'\0'+bytes(rgb)*2)*2))+chunk(b'IEND',b''))

def image_uri(data, media='image/png'):
    return 'data:'+media+';base64,'+base64.b64encode(data).decode()

assert profile['photoData'] is None
png=image_uri(sample_png())
png2=image_uri(sample_png(rgb=(10, 25, 90)))
jpeg='data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAACAAIDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAf/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFAEBAAAAAAAAAAAAAAAAAAAAA//EABQRAQAAAAAAAAAAAAAAAAAAAAD/2gAMAwEAAhEDEQA/AIiAYT//2Q=='
own_photo=call('/profile','PUT',{'photoData':png},s)['photoData']
assert own_photo.startswith('data:image/png;base64,')
assert call('/profile',token=s)['photoData']==own_photo
assert 'photoData' not in call('/me',token=s)
assert 'photoData' not in call('/auth/login','POST',{'email':email,'password':password})
assert call('/profile',token=a)['photoData'] is None
assert call('/profile','PUT',{'phone':'012345679'},s)['photoData']==own_photo
call('/profile','PUT',{'name':'Do not save','photoData':image_uri(sample_png(width=2049))},s,expected=400)
assert call('/profile',token=s)['name']=='Profile Test'
call('/profile','PUT',{'photoData':image_uri(sample_png(), 'image/jpeg')},s,expected=400)
call('/profile','PUT',{'photoData':image_uri(bytes(1048577))},s,expected=400)
call('/profile','PUT',{'photoData':'data:image/svg+xml;base64,PHN2Zy8+'},s,expected=400)
staff_photo=call('/profile','PUT',{'photoData':png2},a)['photoData']
assert staff_photo.startswith('data:image/png;base64,') and staff_photo!=own_photo
assert call('/profile','PUT',{'photoData':jpeg},s)['photoData'].startswith('data:image/jpeg;base64,')
assert call('/profile','PUT',{'photoData':None},s)['photoData'] is None
assert call('/profile',token=a)['photoData']==staff_photo
assert call('/profile','PUT',{'photoData':None},a)['photoData'] is None

data = {'title':'Smoke-test catalog entry','author':'Libra Test','category':'Test',
        'isbn':'test-'+uuid.uuid4().hex[:25],'totalCopies':1}
b = call('/books','POST',data,a)['id']
path = '/books/' + str(b)
call('/books','POST',data,s,expected=403)
call('/saved-books/'+str(b),'POST',token=s)
assert any(book['id']==b for book in call('/saved-books',token=s))
call('/saved-books/'+str(b),'DELETE',token=s)
assert not call('/saved-books',token=s)
loan = call(path+'/borrow','POST',token=s)
assert loan['status']=='PENDING' and loan['durationDays']==7 and loan['dueDate'] is None
assert call(path,token=s)['availableCopies']==1
call(path+'/borrow','POST',token=s,expected=409)
lp='/loans/'+str(loan['id'])
call(lp+'/approve','POST',token=s,expected=403)
assert call(lp+'/approve','POST',token=a)['status']=='BORROWED'
assert call(path,token=s)['availableCopies']==0
assert call(lp+'/return','POST',token=s)['status']=='RETURN_REQUESTED'
assert call(lp+'/complete','POST',token=a)['status']=='RETURNED'
assert call(path,token=s)['availableCopies']==1
reserved=call(path+'/reserve','POST',token=s)
reserve_path='/loans/'+str(reserved['id'])
call(reserve_path+'/ready','POST',token=s,expected=403)
assert call(reserve_path+'/ready','POST',token=a)['status']=='READY'
assert call(path,token=s)['availableCopies']==1
assert call(reserve_path+'/cancel','POST',token=s)['status']=='CANCELED'
reserved=call(path+'/reserve','POST',token=s)
reserve_path='/loans/'+str(reserved['id'])
assert call(reserve_path+'/ready','POST',token=a)['status']=='READY'
assert call(reserve_path+'/approve','POST',token=a)['status']=='BORROWED'
assert call(path,token=s)['availableCopies']==0
assert call(reserve_path+'/return','POST',token=s)['status']=='RETURN_REQUESTED'
assert call(reserve_path+'/complete','POST',token=a)['status']=='RETURNED'
loan=call(path+'/borrow','POST',token=s)
assert call('/loans/'+str(loan['id'])+'/decline','POST',token=a)['status']=='DECLINED'
books = [entry for entry in call('/books',token=s) if entry['id'] != b][:4]
limits = [call('/books/'+str(entry['id'])+'/reserve','POST',token=s) for entry in books[:3]]
call('/books/'+str(books[3]['id'])+'/reserve','POST',token=s,expected=409)
for item in limits:
    call('/loans/'+str(item['id'])+'/cancel','POST',token=s)
assert len(call('/notifications',token=s))>=4
assert call('/notifications/read-all','POST',token=s)['updated']>=4
assert all(n['read'] for n in call('/notifications',token=s))
review=call(path+'/reviews','POST',{'rating':5,'comment':'Smoke test','title':'Great','spoiler':False},s)[0]
rp='/reviews/'+str(review['id'])
assert call(rp,'PUT',{'rating':4,'spoiler':True},s)['rating']==4
assert len(call('/reviews/mine',token=s))==1
call(rp,'DELETE',token=s)
assert not call('/reviews/mine',token=s)
events = call('/events',token=s)
assert events and 'eventDate' in call('/events/'+str(events[0]['id']),token=s)
from datetime import date
upcoming = [event for event in events if event['eventDate'] >= str(date.today())]
if upcoming:
    ep='/events/'+str(upcoming[0]['id'])
    assert call(ep+'/register','POST',token=s)['registered']
    assert call('/events/registrations',token=s)
    call(ep+'/cancel','POST',token=s)
    assert not call('/events/registrations',token=s)
open_count = call('/staff/summary',token=a)['openSupportTickets']
ticket=call('/support/tickets','POST',{'subject':'Smoke test','message':'A local test ticket.'},s)
assert ticket['status']=='OPEN'
tp='/staff/support-tickets/'+str(ticket['id'])+'/status'
call('/staff/support-tickets',expected=401)
call('/staff/support-tickets',token=s,expected=403)
call(tp,'POST',{'status':'RESOLVED'},s,expected=403)
ticket_data=next(t for t in call('/staff/support-tickets?status=OPEN',token=a) if t['id']==ticket['id'])
assert ticket_data['author']=='Profile Test' and 'email' not in ticket_data
assert ticket_data['subject']=='Smoke test' and ticket_data['message']=='A local test ticket.'
assert call('/staff/summary',token=a)['openSupportTickets']==open_count+1
call(tp,'POST',{'status':'INVALID'},a,expected=400)
assert call(tp,'POST',{'status':'RESOLVED'},a)['status']=='RESOLVED'
assert not any(t['id']==ticket['id'] for t in call('/staff/support-tickets?status=OPEN',token=a))
assert any(t['id']==ticket['id'] for t in call('/staff/support-tickets?status=RESOLVED',token=a))
assert call('/staff/summary',token=a)['openSupportTickets']==open_count
assert call(tp,'POST',{'status':'OPEN'},a)['status']=='OPEN'
assert any(t['id']==ticket['id'] for t in call('/staff/support-tickets?status=ALL',token=a))
assert call(path,'DELETE',token=a)['ok']
call(path,token=s,expected=404)
call('/auth/forgot-password','POST',{'email':email},expected=501)
call('/auth/change-password','POST',{'oldPassword':password,'newPassword':password+'-changed'},s)
call('/me',token=other_session,expected=401)
call('/auth/logout','POST',token=s)
call('/me',token=s,expected=401)
print('PASS: sign-in, roles, profiles and private photos, password change, catalog, saved books, loans, inventory, notifications, reviews, events, support, logout')
