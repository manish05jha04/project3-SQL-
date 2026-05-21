create database Retail_analysis
use Retail_analysis
-----Data understanding & preparation
--1)
select count(*) as total_row from customer         --->To find no. of rows in table.
union
select count(*) as total_row from prod_cat_info
union
select count(*) as total_row from Transactions

SELECT COUNT(*) AS NumberOfTables   ---->To find no. of table in database.
FROM INFORMATION_SCHEMA.TABLES
--2)
select count(distinct(transaction_id)) as return_trans_count from Transactions
where Qty < 0

--3)
select convert(date,tran_date,105) as trans_date  from Transactions
--4)
select max(tran_date)as last_date,min(tran_date)as Ist_date ,datediff(day,min(tran_date),max(tran_date))as days_,
datediff(MONTH,min(tran_date),max(tran_date))as months,datediff(year,min(tran_date),max(tran_date))as years
from Transactions
--5)
select prod_cat from prod_cat_info
where prod_subcat ='Diy'



------------DATA ANALYSIS----------------
--1)which channel is most frequently used for transaction?
select Store_type,count(Store_type)as channel_count from Transactions
group by Store_type
order by channel_count desc

--2)what is the count of male and female customers in datebase?
select gender, count(*)as count_ from Customer
where gender is not null
group by gender

--3)From which city do we have the maximum number of customers and how many ?
select city_code,count(city_code)as city_count from Customer
group by city_code
order by city_code desc
--4)How many sub_cate are there under the book category ?
select prod_cat,count(prod_subcat)as sub_cate_count from prod_cat_info
where prod_cat = 'Books'
group by prod_cat
--5)What is the maximum quantity of products ever ordered ?
select prod_cat_code,max(Qty)as max_ordered  from Transactions 
group by  prod_cat_code

--6)What is the net total revenue generated in categories Electronics & Books?
select p.prod_cat,round(sum(t.total_amt),2) as revenue from Transactions as t
inner join prod_cat_info as p
on t.prod_cat_code = p.prod_cat_code
             and 
   t.prod_subcat_code = p.prod_sub_cat_code
where p.prod_cat in ('books','electronics')
group by p.prod_cat
order by revenue desc
--7)How many customers have >10 transations with us,excluding returns ?
select count(*)as cus_count from(
                     select cust_id,count(transaction_id)as transation_count from Transactions
                     where Qty >=1
                     group by cust_id
                     having count(transaction_id) > 10
                     ) as x
--8)What is the combined revenue earned from the "Electronics" & "clothing" categories from "flagship stores"?
select * from (
               select Store_type,round(sum(t.total_amt),2) as revenue from Transactions as t
               inner join prod_cat_info as p
               on t.prod_cat_code = p.prod_cat_code
                            and 
                  t.prod_subcat_code = p.prod_sub_cat_code
               where p.prod_cat = 'books'
                                or
                     p.prod_cat = 'clothing'
                              and
                    Qty >0
               group by Store_type
               ) as x
where Store_type = 'flagship store';
--9)What is the total revenue generated from "Male" customers in "Electronics" category ? Output should display total revenue by prod sub-cat. 
select prod_subcat,sum(revenue) as total_revenue_by_subcat from (
               select customer_Id,gender,t.prod_cat_code,sum(total_amt)as revenue,p.prod_cat ,p.prod_subcat from Customer as c
               left join Transactions as t
               on c.customer_Id = t.cust_id
               inner join prod_cat_info as p
               on t.prod_cat_code = p.prod_cat_code
                               and
                  t.prod_subcat_code = p.prod_sub_cat_code
               where Gender = 'M' and Qty>0
               group by customer_Id,t.prod_cat_code,p.prod_cat,gender,p.prod_subcat) as x
where prod_cat = 'electronics'
group by prod_subcat
--10)What is % of sales and returns by product sub category; display only top 5 sub categories in terms of sales?
select * from (select top 5 p.prod_subcat,sum(t.total_amt) as total_sales,(sum(t.total_amt)/(select sum(total_amt) from Transactions where total_amt > 0))as percentage_sales
               from prod_cat_info as p 
               left join Transactions as t              
                on p.prod_cat_code = t.prod_cat_code                  --total sales
                                and
                  p.prod_sub_cat_code = t.prod_subcat_code
               where t.total_amt >0
               group by  p.prod_subcat
               order by total_sales desc) as x
full outer join
           (select top 5 p.prod_subcat,sum(t.total_amt) as total_return,(sum(t.total_amt)/(select sum(total_amt) from Transactions where total_amt < 0))as percentage_return
           from prod_cat_info as p 
           left join Transactions as t              
            on p.prod_cat_code = t.prod_cat_code
                            and                                         ---total returns
              p.prod_sub_cat_code = t.prod_subcat_code
           where t.total_amt < 0
           group by  p.prod_subcat
           order by total_return desc) as y
on x.prod_subcat =y.prod_subcat

--11)For all customers aged b/w 25 to 35yrs find what is the net total revenue generated by these consumers in
--   last 30 days of transactions from max transaction date available in the data?
select x.*,y.tran_date from
  (select c.customer_Id,datediff(year,c.dob,max(tran_date))as age, sum(total_amt)as revenue
  from Customer as c
  left join transactions as t
  on c.customer_id = t.cust_id
  where Qty>0
  group by c.customer_Id, c.dob
  having datediff(year,c.dob,max(tran_date)) between 25 and 35)as x
inner join               
  (select c.customer_Id,tran_date
  from Customer as c
  left join transactions as t
  on c.customer_id = t.cust_id
  where tran_date>= (select dateadd(day,-30,max(tran_date)) from Transactions)
  group by c.customer_Id ,tran_date)as y
on x.customer_Id = y.customer_Id

--12)Which product category has seen the max value of return in the last 3 months of transaction?
select top 1 p.prod_cat, sum(total_amt)as return_amt,dateadd(month,-3,max(tran_date)) as last_3months,sum(Qty)as return_qty
from transactions as t
left join prod_cat_info as p
on t.prod_cat_code = p.prod_cat_code                                   --Last 3 months return
                and
   t.prod_subcat_code = p.prod_sub_cat_code
where tran_date >= (select dateadd(month,-3,max(tran_date)) from Transactions)
               and
      Qty < 0
group by p.prod_cat
order by return_qty

--13)Which store_type sells the maximum product;by value of sales amount and by quantity sold?
select top 1 Store_type,sum(qty)as quantity,sum(total_amt)as total_sales from Transactions
where Qty >0
group by Store_type 
order by quantity desc
--14)what are the categories for which averege revenue is above the overall averege?
select p.prod_cat,avg(total_amt)as avg_revenue from Transactions as t
inner join prod_cat_info as p
on t.prod_cat_code = p.prod_cat_code
and t.prod_subcat_code = p.prod_sub_cat_code
where qty >0
group by  p.prod_cat
having avg(total_amt) > (select avg(total_amt) from Transactions where qty >0);
--15)Find the average and total revenue by each subcategory for the categories which are among top 5 categories in term of quantity sold?

select p.prod_sub_cat_code,sum(total_amt)as revenue,avg(total_amt) as avg_revenue
from Transactions as t
inner join prod_cat_info as p
on t.prod_cat_code = p.prod_cat_code
and t.prod_subcat_code = p.prod_sub_cat_code
where qty > 0  and p.prod_cat_code in (select top 5 p.prod_cat_code
                                    from Transactions as t
                                    inner join prod_cat_info as p
                                    on t.prod_cat_code = p.prod_cat_code
                                    and t.prod_subcat_code = p.prod_sub_cat_code
                                    where qty >0
                                    group by p.prod_cat_code
                                    order by sum(qty) desc)
group by  p.prod_sub_cat_code;

--15)with ctes(common table expression)
with highest_qty_category
As(select top 5 p.prod_cat_code,prod_cat,sum(qty)as quantity
   from Transactions as t
   inner join prod_cat_info as p
   on t.prod_cat_code = p.prod_cat_code
   and t.prod_subcat_code = p.prod_sub_cat_code                    --Ist ctes
   where qty >0
   group by p.prod_cat_code,prod_cat
   order by sum(qty) desc),

subcaterory_info_for_high_quantity_sales
As(select p.prod_sub_cat_code,sum(total_amt)as revenue,avg(total_amt) as avg_revenue
   from Transactions as t
   inner join prod_cat_info as p
   on t.prod_cat_code = p.prod_cat_code                                  --2nd ctes
   and t.prod_subcat_code = p.prod_sub_cat_code                        
   where qty > 0  and p.prod_cat_code in (select prod_cat_code from highest_qty_category)
   group by p.prod_sub_cat_code)
select * from subcaterory_info_for_high_quantity_sales
   






       





