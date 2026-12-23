class LedgersController < ApplicationController
  before_action :set_ledger, only: %i[ edit update destroy select ]
  helper_method :ledger_return_path

  def index
    @ledgers = Current.character.led_ledgers.active.order(:name)

    respond_to do |format|
      format.html
      # TODO: My idea for reusing this for the ledger selection was wrong, these will need to be moved.
      # format.turbo_stream
    end
  end

  def new
    @ledger = Current.character.led_ledgers.build
  end

  def edit
  end

  def create
    @ledger = Current.character.led_ledgers.build(ledger_params)

    if @ledger.save
      Current.session.activate_ledger!(@ledger)
      redirect_to ledger_dashboard_path(@ledger), notice: "Ledger was successfully created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @ledger.update(ledger_params)
      redirect_to ledger_return_path(@ledger), notice: "Ledger was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def select
    Current.session.activate_ledger!(@ledger)
    redirect_to ledger_dashboard_path(@ledger), status: :see_other
  end

  def destroy
    @ledger.soft_delete!
    redirect_to ledgers_path, notice: "Ledger was successfully deleted.", status: :see_other
  end

  private
    def set_ledger
      @ledger = Current.character.led_ledgers.active.find(params.expect(:id))
    end

    def ledger_params
      params.expect(ledger: [ :name, :description ])
    end

    def ledger_return_path(ledger)
      Current.ledger == ledger ? ledger_dashboard_path(ledger) : ledgers_path
    end
end
