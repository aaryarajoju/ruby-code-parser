# /test_code/sample.rb
#
# Test file containing various design principle violations
# for testing the Ruby Code Parser.

# =============================================================================
# SRP Violation: This class does too many things
# =============================================================================
class GodClass
  attr_accessor :name, :email, :phone, :address, :role, :status

  def initialize(name)
    @name = name
    @users = []
    @reports = []
    @settings = {}
  end

  def load_users
    @users = User.all
  end

  def save_users
    @users.each(&:save)
  end

  def email_report
    Mailer.send(@reports)
  end

  def calculate_payroll
    @users.map { |u| u.salary * 1.2 }
  end

  def export_pdf
    PDFGenerator.new.generate(@reports)
  end

  def log_activity
    Logger.log("Activity logged")
  end

  def sync_to_cloud
    CloudService.sync(@users)
  end

  def generate_backup
    BackupService.new.run
  end
end

# =============================================================================
# Law of Demeter Violation: Long method chains
# =============================================================================
class OrderProcessor
  def process_order(order)
    # Violation: chain of 4+ calls
    customer_email = order.customer.account.contact_info.primary_email
    
    # Another violation
    shipping_address = order.customer.addresses.shipping.first.formatted_address
    
    # Yet another violation
    discount = order.customer.loyalty_program.current_tier.discount_percentage
    
    total = order.items.sum(&:price) * (1 - discount)
    
    OrderMailer.send_confirmation(customer_email, total)
  end
end

# =============================================================================
# Information Expert Violation: Feature Envy
# =============================================================================
class ReportGenerator
  def generate_user_report(user)
    # This method knows too much about User's internal structure
    # It should be in the User class instead
    
    report = "Name: #{user.name}\n"
    report += "Email: #{user.email}\n"
    report += "Role: #{user.role}\n"
    report += "Department: #{user.department.name}\n"
    report += "Manager: #{user.manager.name}\n"
    report += "Salary: #{user.payroll.current_salary}\n"
    report += "Bonus: #{user.payroll.calculate_bonus}\n"
    report += "Total: #{user.payroll.total_compensation}\n"
    
    PDFBuilder.new.build(report)
  end
end

# =============================================================================
# Overuse of Class Methods
# =============================================================================
class UserService
  def self.find_by_email(email)
    User.find_by(email: email)
  end

  def self.find_by_name(name)
    User.where("name LIKE ?", "%#{name}%")
  end

  def self.create_user(params)
    User.create(params)
  end

  def self.delete_user(id)
    User.find(id).destroy
  end

  def self.update_user(id, params)
    User.find(id).update(params)
  end

  def self.authenticate(email, password)
    user = find_by_email(email)
    user&.authenticate(password)
  end

  def self.send_welcome_email(user)
    Mailer.welcome(user).deliver_later
  end

  # Only one instance method
  def instance_helper
    # minimal instance method
  end
end

# =============================================================================
# Clean Class (No violations) - for comparison
# =============================================================================
class CleanUser
  attr_reader :name, :email

  def initialize(name:, email:)
    @name = name
    @email = email
  end

  def formatted_name
    name.titleize
  end

  def email_domain
    email.split('@').last
  end
end
